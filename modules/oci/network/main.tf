# Data sources
data "oci_identity_availability_domains" "ads" {
  compartment_id = var.compartment_id
}

# VCN
resource "oci_core_vcn" "main" {
  compartment_id = var.compartment_id
  cidr_blocks    = [var.vcn_cidr]
  display_name   = var.vcn_name
  dns_label      = var.vcn_dns_label

  freeform_tags = var.tags
}

# Internet Gateway
resource "oci_core_internet_gateway" "main" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.vcn_name}-igw"
  enabled        = true

  freeform_tags = var.tags
}

# Public Subnet
resource "oci_core_subnet" "public" {
  compartment_id      = var.compartment_id
  vcn_id              = oci_core_vcn.main.id
  cidr_block          = var.public_subnet_cidr
  display_name        = "${var.vcn_name}-public-subnet"
  dns_label           = "public"
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name

  route_table_id    = oci_core_route_table.public.id
  security_list_ids = [oci_core_security_list.public.id]

  freeform_tags = var.tags
}

# Private Subnet
resource "oci_core_subnet" "private" {
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.main.id
  cidr_block                 = var.private_subnet_cidr
  display_name               = "${var.vcn_name}-private-subnet"
  dns_label                  = "private"
  availability_domain        = data.oci_identity_availability_domains.ads.availability_domains[0].name
  prohibit_public_ip_on_vnic = true

  route_table_id    = var.enable_tailscale ? oci_core_route_table.private_with_tailscale[0].id : oci_core_route_table.private.id
  security_list_ids = [oci_core_security_list.private.id]

  freeform_tags = var.tags
}

# NAT Gateway (optional - may require service limit increase)
resource "oci_core_nat_gateway" "main" {
  count          = var.enable_nat_gateway ? 1 : 0
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.vcn_name}-nat"

  freeform_tags = var.tags
}

# Public Route Table
resource "oci_core_route_table" "public" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.vcn_name}-public-rt"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.main.id
  }

  freeform_tags = var.tags
}

# Private Route Table (always created, routes are optional)
resource "oci_core_route_table" "private" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.vcn_name}-private-rt"

  dynamic "route_rules" {
    for_each = var.enable_nat_gateway ? [1] : []
    content {
      destination       = "0.0.0.0/0"
      destination_type  = "CIDR_BLOCK"
      network_entity_id = oci_core_nat_gateway.main[0].id
    }
  }

  # Route to home network via VPN (only when VPN is enabled)
  dynamic "route_rules" {
    for_each = var.enable_vpn ? var.home_network_cidrs : []
    content {
      destination       = route_rules.value
      destination_type  = "CIDR_BLOCK"
      network_entity_id = oci_core_drg.main[0].id
    }
  }

  freeform_tags = var.tags
}

# Public Security List
resource "oci_core_security_list" "public" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.vcn_name}-public-sl"

  # Egress Rules
  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
  }

  # Ingress Rules
  ingress_security_rules {
    protocol = "6" # TCP
    source   = "0.0.0.0/0"
    tcp_options {
      min = 22
      max = 22
    }
  }

  ingress_security_rules {
    protocol = "6" # TCP
    source   = "0.0.0.0/0"
    tcp_options {
      min = 80
      max = 80
    }
  }

  ingress_security_rules {
    protocol = "6" # TCP
    source   = "0.0.0.0/0"
    tcp_options {
      min = 443
      max = 443
    }
  }

  # Allow traffic from home network
  dynamic "ingress_security_rules" {
    for_each = var.home_network_cidrs
    content {
      protocol = "all"
      source   = ingress_security_rules.value
    }
  }

  freeform_tags = var.tags
}

# Private Security List
resource "oci_core_security_list" "private" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.vcn_name}-private-sl"

  # Egress Rules
  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
  }

  # Ingress Rules - Allow all traffic from VCN
  ingress_security_rules {
    protocol = "all"
    source   = var.vcn_cidr
  }

  # Allow traffic from home network
  dynamic "ingress_security_rules" {
    for_each = var.home_network_cidrs
    content {
      protocol = "all"
      source   = ingress_security_rules.value
    }
  }

  freeform_tags = var.tags
}

# Customer Premises Equipment (CPE) for VPN
resource "oci_core_cpe" "home" {
  count          = var.enable_vpn ? 1 : 0
  compartment_id = var.compartment_id
  display_name   = "${var.vcn_name}-home-cpe"
  ip_address     = var.home_public_ip

  freeform_tags = var.tags
}

# DRG (Dynamic Routing Gateway) for VPN
resource "oci_core_drg" "main" {
  count          = var.enable_vpn ? 1 : 0
  compartment_id = var.compartment_id
  display_name   = "${var.vcn_name}-drg"

  freeform_tags = var.tags
}

# DRG Attachment
resource "oci_core_drg_attachment" "vcn" {
  count  = var.enable_vpn ? 1 : 0
  drg_id = oci_core_drg.main[0].id

  network_details {
    id   = oci_core_vcn.main.id
    type = "VCN"
  }

  display_name = "${var.vcn_name}-drg-attachment"

  freeform_tags = var.tags
}

# IPSec Connection
resource "oci_core_ipsec" "home_connection" {
  count          = var.enable_vpn ? 1 : 0
  compartment_id = var.compartment_id
  cpe_id         = oci_core_cpe.home[0].id
  drg_id         = oci_core_drg.main[0].id
  display_name   = "${var.vcn_name}-home-ipsec"

  static_routes = var.home_network_cidrs

  freeform_tags = var.tags
}

# Route table entry for Tailscale networks via the router instance
resource "oci_core_route_table_attachment" "private_tailscale_routes" {
  count          = var.enable_tailscale ? 1 : 0
  subnet_id      = oci_core_subnet.private.id
  route_table_id = oci_core_route_table.private_with_tailscale[0].id
}

resource "oci_core_route_table" "private_with_tailscale" {
  count          = var.enable_tailscale ? 1 : 0
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.vcn_name}-private-rt-tailscale"

  dynamic "route_rules" {
    for_each = var.enable_nat_gateway ? [1] : []
    content {
      destination       = "0.0.0.0/0"
      destination_type  = "CIDR_BLOCK"
      network_entity_id = oci_core_nat_gateway.main[0].id
    }
  }

  # Route to Tailscale networks (disabled - requires compute instance)
  # dynamic "route_rules" {
  #   for_each = var.enable_tailscale ? var.tailscale_network_cidrs : []
  #   content {
  #     destination       = route_rules.value
  #     destination_type  = "CIDR_BLOCK"
  #     network_entity_id = "TAILSCALE_ROUTER_PRIVATE_IP"
  #   }
  # }

  # Route to home network via VPN (if both are enabled)
  dynamic "route_rules" {
    for_each = var.enable_vpn ? var.home_network_cidrs : []
    content {
      destination       = route_rules.value
      destination_type  = "CIDR_BLOCK"
      network_entity_id = oci_core_drg.main[0].id
    }
  }

  freeform_tags = var.tags
}
