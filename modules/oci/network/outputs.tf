output "vcn_id" {
  description = "The OCID of the VCN"
  value       = oci_core_vcn.main.id
}

output "vcn_cidr" {
  description = "The CIDR block of the VCN"
  value       = oci_core_vcn.main.cidr_blocks[0]
}

output "public_subnet_id" {
  description = "The OCID of the public subnet"
  value       = oci_core_subnet.public.id
}

output "private_subnet_id" {
  description = "The OCID of the private subnet"
  value       = oci_core_subnet.private.id
}

output "internet_gateway_id" {
  description = "The OCID of the Internet Gateway"
  value       = oci_core_internet_gateway.main.id
}

output "nat_gateway_id" {
  description = "The OCID of the NAT Gateway"
  value       = var.enable_nat_gateway ? oci_core_nat_gateway.main[0].id : null
}

output "drg_id" {
  description = "The OCID of the Dynamic Routing Gateway"
  value       = var.enable_vpn ? oci_core_drg.main[0].id : null
}

output "ipsec_connection_id" {
  description = "The OCID of the IPSec connection"
  value       = var.enable_vpn ? oci_core_ipsec.home_connection[0].id : null
}
