# main.tf - K3s Workload Module

# This module installs k3s on existing compute instances
# It requires the compute_base module to have already created the instances

resource "random_password" "k3s_token" {
  count   = var.enabled ? 1 : 0
  length  = 64
  special = true
}

locals {
  k3s_token = var.enabled ? random_password.k3s_token[0].result : ""
}

# Cloud-init template for control plane
data "template_file" "k3s_control_plane_init" {
  count = var.enabled ? 1 : 0
  
  template = file("${path.module}/templates/k3s-control-plane-init.yaml")
  vars = {
    cluster_name       = var.cluster_name
    node_token         = local.k3s_token
    tailscale_auth_key = var.tailscale_auth_key
  }
}

# Cloud-init template for worker nodes
data "template_file" "k3s_worker_init" {
  count = var.enabled && var.instance_count > 1 ? 1 : 0
  
  template = file("${path.module}/templates/k3s-worker-init.yaml")
  vars = {
    cluster_name       = var.cluster_name
    node_token         = local.k3s_token
    control_plane_ip   = var.primary_instance_private_ip
    tailscale_auth_key = var.tailscale_auth_key
  }
}

# Network Security Rules for k3s
resource "oci_core_network_security_group_security_rule" "k3s_api" {
  count                     = var.enabled ? 1 : 0
  network_security_group_id = var.nsg_id
  direction                 = "INGRESS"
  protocol                  = "6" # TCP
  
  source      = "0.0.0.0/0"
  source_type = "CIDR_BLOCK"
  
  tcp_options {
    destination_port_range {
      min = 6443
      max = 6443
    }
  }
}

# Internal cluster communication (between nodes)
resource "oci_core_network_security_group_security_rule" "k3s_internal" {
  count                     = var.enabled ? 1 : 0
  network_security_group_id = var.nsg_id
  direction                 = "INGRESS"
  protocol                  = "all"
  
  source      = var.nsg_id
  source_type = "NETWORK_SECURITY_GROUP"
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

# Use null_resource to install k3s on the instances
resource "null_resource" "k3s_control_plane_setup" {
  count = var.enabled ? 1 : 0
  
  connection {
    type        = "ssh"
    user        = "ubuntu"
    private_key = file(var.ssh_private_key_path)
    host        = var.primary_instance_public_ip
  }
  
  provisioner "remote-exec" {
    inline = [
      "echo 'Installing k3s control plane...'",
      "echo '${data.template_file.k3s_control_plane_init[0].rendered}' | sudo tee /tmp/cloud-init.yaml > /dev/null",
      "sudo cloud-init clean",
      "sudo cloud-init -f /tmp/cloud-init.yaml init",
      "sudo cloud-init -f /tmp/cloud-init.yaml modules --mode=config",
      "sudo cloud-init -f /tmp/cloud-init.yaml modules --mode=final"
    ]
  }
}

# Worker nodes setup (if instance_count > 1)
resource "null_resource" "k3s_worker_setup" {
  count = var.enabled && var.instance_count > 1 ? var.instance_count - 1 : 0
  
  connection {
    type        = "ssh"
    user        = "ubuntu"
    private_key = file(var.ssh_private_key_path)
    host        = var.instance_public_ips[count.index + 1]
  }
  
  provisioner "remote-exec" {
    inline = [
      "echo 'Installing k3s worker node...'",
      "echo '${data.template_file.k3s_worker_init[0].rendered}' | sudo tee /tmp/cloud-init.yaml > /dev/null",
      "sudo cloud-init clean",
      "sudo cloud-init -f /tmp/cloud-init.yaml init",
      "sudo cloud-init -f /tmp/cloud-init.yaml modules --mode=config",
      "sudo cloud-init -f /tmp/cloud-init.yaml modules --mode=final"
    ]
  }
  
  depends_on = [null_resource.k3s_control_plane_setup]
}
