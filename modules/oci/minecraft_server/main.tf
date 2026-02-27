# main.tf - Minecraft Server Workload Module

# This module installs Minecraft on existing compute instances
# It requires the compute_base module to have already created the instances

data "oci_objectstorage_namespace" "ns" {
  compartment_id = var.compartment_id
}

resource "random_string" "suffix" {
  length  = 8
  special = false
  upper   = false
}

locals {
  namespace       = data.oci_objectstorage_namespace.ns.namespace
  bucket_name     = var.enable_backups ? "${var.server_name}-backups-${random_string.suffix.result}" : ""
  minecraft_port  = 25565
  all_tcp_ports   = concat([local.minecraft_port], var.additional_tcp_ports)
  all_udp_ports   = var.additional_udp_ports
}

# Object Storage Bucket for backups
resource "oci_objectstorage_bucket" "minecraft_backups" {
  count          = var.enabled && var.enable_backups ? 1 : 0
  compartment_id = var.compartment_id
  namespace      = local.namespace
  name           = local.bucket_name
  access_type    = "NoPublicAccess"
}

# Lifecycle Policy
resource "oci_objectstorage_object_lifecycle_policy" "backup_retention" {
  count     = var.enabled && var.enable_backups ? 1 : 0
  namespace = local.namespace
  bucket    = oci_objectstorage_bucket.minecraft_backups[0].name
  
  rules {
    action     = "DELETE"
    is_enabled = true
    name       = "delete-old-backups"
    object_name_filter {
      inclusion_prefixes = ["backups/"]
    }
    time_amount = var.backup_retention_days
    time_unit   = "DAYS"
    target      = "objects"
  }
}

# Cloud-init template
data "template_file" "minecraft_init" {
  count = var.enabled ? 1 : 0
  
  template = file("${path.module}/templates/cloud-init.yaml")
  vars = {
    server_name            = var.server_name
    minecraft_version      = var.minecraft_version
    modpack_name           = var.modpack_name
    modpack_version        = var.modpack_version
    server_jar_url         = var.server_jar_url
    min_memory             = var.min_memory
    max_memory             = var.max_memory
    bucket_name            = local.bucket_name
    bucket_namespace       = local.namespace
    backup_schedule        = var.backup_schedule
    enable_backups         = var.enable_backups
    tailscale_auth_key     = var.tailscale_auth_key
    enable_auto_shutdown   = var.enable_auto_shutdown
    auto_shutdown_timeout  = var.auto_shutdown_timeout_minutes
    tcp_ports              = join(",", local.all_tcp_ports)
    udp_ports              = join(",", local.all_udp_ports)
    server_properties_json = jsonencode(var.server_properties)
    ops_json               = jsonencode(var.ops_list)
  }
}

# Network Security Rules for Minecraft
resource "oci_core_network_security_group_security_rule" "minecraft_tcp" {
  count                     = var.enabled ? length(local.all_tcp_ports) * length(var.game_ip_addresses) : 0
  network_security_group_id = var.nsg_id
  direction                 = "INGRESS"
  protocol                  = "6" # TCP
  
  source      = var.game_ip_addresses[count.index % length(var.game_ip_addresses)]
  source_type = "CIDR_BLOCK"
  
  tcp_options {
    destination_port_range {
      min = local.all_tcp_ports[floor(count.index / length(var.game_ip_addresses))]
      max = local.all_tcp_ports[floor(count.index / length(var.game_ip_addresses))]
    }
  }
}

resource "oci_core_network_security_group_security_rule" "minecraft_udp" {
  count                     = var.enabled ? length(local.all_udp_ports) * length(var.game_ip_addresses) : 0
  network_security_group_id = var.nsg_id
  direction                 = "INGRESS"
  protocol                  = "17" # UDP
  
  source      = var.game_ip_addresses[count.index % length(var.game_ip_addresses)]
  source_type = "CIDR_BLOCK"
  
  udp_options {
    destination_port_range {
      min = local.all_udp_ports[floor(count.index / length(var.game_ip_addresses))]
      max = local.all_udp_ports[floor(count.index / length(var.game_ip_addresses))]
    }
  }
}

# Tailscale port
resource "oci_core_network_security_group_security_rule" "tailscale" {
  count                     = var.enabled && var.tailscale_auth_key != "" ? 1 : 0
  network_security_group_id = var.nsg_id
  direction                 = "INGRESS"
  protocol                  = "17" # UDP
  
  source      = "0.0.0.0/0"
  source_type = "CIDR_BLOCK"
  
  udp_options {
    destination_port_range {
      min = 41641
      max = 41641
    }
  }
}

# Dynamic Group for Instance Principal
resource "oci_identity_dynamic_group" "minecraft_instance" {
  count          = var.enabled && var.enable_backups ? 1 : 0
  compartment_id = var.compartment_id
  name           = "${var.server_name}-dg-${random_string.suffix.result}"
  description    = "Dynamic group for Minecraft server instance"
  
  matching_rule = "Any {instance.id = '${var.primary_instance_id}'}"
}

# IAM Policy
resource "oci_identity_policy" "minecraft_storage" {
  count          = var.enabled && var.enable_backups ? 1 : 0
  compartment_id = var.compartment_id
  name           = "${var.server_name}-policy-${random_string.suffix.result}"
  description    = "Allow Minecraft server to access backup bucket"
  
  statements = [
    "Allow dynamic-group ${oci_identity_dynamic_group.minecraft_instance[0].name} to manage objects in compartment id ${var.compartment_id} where target.bucket.name='${local.bucket_name}'",
    "Allow dynamic-group ${oci_identity_dynamic_group.minecraft_instance[0].name} to read buckets in compartment id ${var.compartment_id}"
  ]
}

# Use null_resource to run cloud-init script on the instance
resource "null_resource" "minecraft_setup" {
  count = var.enabled ? 1 : 0
  
  connection {
    type        = "ssh"
    user        = "ubuntu"
    private_key = file(var.ssh_private_key_path)
    host        = var.primary_instance_public_ip
  }
  
  provisioner "remote-exec" {
    inline = [
      "echo 'Installing Minecraft server...'",
      "echo '${data.template_file.minecraft_init[0].rendered}' | sudo tee /tmp/cloud-init.yaml > /dev/null",
      "sudo cloud-init clean",
      "sudo cloud-init -f /tmp/cloud-init.yaml init",
      "sudo cloud-init -f /tmp/cloud-init.yaml modules --mode=config",
      "sudo cloud-init -f /tmp/cloud-init.yaml modules --mode=final"
    ]
  }
  
  depends_on = [
    oci_objectstorage_bucket.minecraft_backups,
    oci_identity_policy.minecraft_storage
  ]
}
