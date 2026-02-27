# outputs.tf - Base Compute Module Outputs

output "instance_ids" {
  description = "List of instance OCIDs"
  value       = oci_core_instance.instances[*].id
}

output "instance_public_ips" {
  description = "List of public IP addresses"
  value       = oci_core_instance.instances[*].public_ip
}

output "instance_private_ips" {
  description = "List of private IP addresses"
  value       = oci_core_instance.instances[*].private_ip
}

output "instance_names" {
  description = "List of instance display names"
  value       = oci_core_instance.instances[*].display_name
}

output "primary_instance_id" {
  description = "Primary (first) instance OCID"
  value       = length(oci_core_instance.instances) > 0 ? oci_core_instance.instances[0].id : null
}

output "primary_public_ip" {
  description = "Primary instance public IP"
  value       = length(oci_core_instance.instances) > 0 ? oci_core_instance.instances[0].public_ip : null
}

output "primary_private_ip" {
  description = "Primary instance private IP"
  value       = length(oci_core_instance.instances) > 0 ? oci_core_instance.instances[0].private_ip : null
}

output "nsg_id" {
  description = "Network Security Group ID"
  value       = oci_core_network_security_group.compute_nsg.id
}

output "instance_count" {
  description = "Number of instances created"
  value       = var.instance_count
}

output "instance_specs" {
  description = "Specifications per instance"
  value = {
    ocpu_per_instance    = local.ocpu_per_instance
    memory_per_instance  = local.memory_per_instance
    storage_per_instance = local.storage_per_instance
  }
}
