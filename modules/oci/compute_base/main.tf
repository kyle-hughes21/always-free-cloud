# main.tf - Base Compute Module

# Data Sources
data "oci_identity_availability_domains" "ads" {
  compartment_id = var.compartment_id
}

data "oci_core_images" "ubuntu_arm" {
  compartment_id           = var.compartment_id
  operating_system         = "Canonical Ubuntu"
  operating_system_version = "22.04"
  shape                    = "VM.Standard.A1.Flex"
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

# Locals
locals {
  ad_name = var.availability_domain != "" ? var.availability_domain : data.oci_identity_availability_domains.ads.availability_domains[0].name

  # Calculate resources per instance
  total_ocpu    = var.total_ocpu
  total_memory  = var.total_memory_gb
  total_storage = var.total_storage_gb

  ocpu_per_instance    = var.instance_count > 0 ? floor(local.total_ocpu / var.instance_count) : 0
  memory_per_instance  = var.instance_count > 0 ? floor(local.total_memory / var.instance_count) : 0
  storage_per_instance = var.instance_count > 0 ? floor(local.total_storage / var.instance_count) : 0

  instance_tags = merge(
    var.tags,
    {
      Name    = var.instance_name_prefix
      Purpose = "base-compute"
    }
  )
}

# Network Security Group
resource "oci_core_network_security_group" "compute_nsg" {
  compartment_id = var.compartment_id
  vcn_id         = var.vcn_id
  display_name   = "${var.instance_name_prefix}-nsg"

  freeform_tags = local.instance_tags
}

# SSH Access
resource "oci_core_network_security_group_security_rule" "ssh_ingress" {
  count                     = length(var.admin_ip_addresses)
  network_security_group_id = oci_core_network_security_group.compute_nsg.id
  direction                 = "INGRESS"
  protocol                  = "6" # TCP

  source      = var.admin_ip_addresses[count.index]
  source_type = "CIDR_BLOCK"

  tcp_options {
    destination_port_range {
      min = 22
      max = 22
    }
  }
}

# Egress rule
resource "oci_core_network_security_group_security_rule" "egress_all" {
  network_security_group_id = oci_core_network_security_group.compute_nsg.id
  direction                 = "EGRESS"
  protocol                  = "all"

  destination      = "0.0.0.0/0"
  destination_type = "CIDR_BLOCK"
}

# K3s API server (TCP 6443) — only needed for kubectl from outside the cluster.
# Restricted to admin_ip_addresses; cloudflared serves all in-cluster traffic.
resource "oci_core_network_security_group_security_rule" "k3s_api_ingress" {
  count                     = var.enable_k3s_rules ? length(var.admin_ip_addresses) : 0
  network_security_group_id = oci_core_network_security_group.compute_nsg.id
  direction                 = "INGRESS"
  protocol                  = "6" # TCP

  source      = var.admin_ip_addresses[count.index]
  source_type = "CIDR_BLOCK"

  tcp_options {
    destination_port_range {
      min = 6443
      max = 6443
    }
  }
}

# Intra-NSG all-protocol — control plane <-> workers, kubelet, flannel/etc.
resource "oci_core_network_security_group_security_rule" "k3s_internal" {
  count                     = var.enable_k3s_rules ? 1 : 0
  network_security_group_id = oci_core_network_security_group.compute_nsg.id
  direction                 = "INGRESS"
  protocol                  = "all"

  source      = oci_core_network_security_group.compute_nsg.id
  source_type = "NETWORK_SECURITY_GROUP"
}

# Compute Instances
resource "oci_core_instance" "instances" {
  count               = var.instance_count
  availability_domain = local.ad_name
  compartment_id      = var.compartment_id
  display_name        = var.instance_count > 1 ? "${var.instance_name_prefix}-${count.index + 1}" : var.instance_name_prefix
  shape               = "VM.Standard.A1.Flex"

  shape_config {
    ocpus         = local.ocpu_per_instance
    memory_in_gbs = local.memory_per_instance
  }

  create_vnic_details {
    subnet_id              = var.subnet_id
    display_name           = var.instance_count > 1 ? "${var.instance_name_prefix}-${count.index + 1}-vnic" : "${var.instance_name_prefix}-vnic"
    assign_public_ip       = var.assign_public_ip
    hostname_label         = var.instance_count > 1 ? "${var.instance_name_prefix}-${count.index + 1}" : var.instance_name_prefix
    nsg_ids                = [oci_core_network_security_group.compute_nsg.id]
    skip_source_dest_check = false
  }

  source_details {
    source_type             = "image"
    source_id               = data.oci_core_images.ubuntu_arm.images[0].id
    boot_volume_size_in_gbs = local.storage_per_instance
  }

  metadata = {
    ssh_authorized_keys = var.ssh_public_key
    user_data           = var.cloud_init_script != "" ? base64encode(var.cloud_init_script) : null
  }

  agent_config {
    are_all_plugins_disabled = false
    is_management_disabled   = false
    is_monitoring_disabled   = false

    plugins_config {
      desired_state = "ENABLED"
      name          = "OS Management Service Agent"
    }
    plugins_config {
      desired_state = "ENABLED"
      name          = "Compute Instance Run Command"
    }
    plugins_config {
      desired_state = "ENABLED"
      name          = "Compute Instance Monitoring"
    }
  }

  availability_config {
    recovery_action = "RESTORE_INSTANCE"
  }

  freeform_tags = merge(
    local.instance_tags,
    {
      Index = count.index
    }
  )
}
