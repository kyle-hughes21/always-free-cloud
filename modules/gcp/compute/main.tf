# GCP Always-Free Tier Monitoring Instance
# Free tier includes: 1 e2-micro instance, 30GB HDD, 1GB outbound data per month

terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

# Static IP address (free tier includes 1)
resource "google_compute_address" "monitoring_ip" {
  count  = var.enable_static_ip ? 1 : 0
  name   = "${var.instance_name}-ip"
  region = var.region
}

# Persistent disk for monitoring data (free tier includes 30GB)
resource "google_compute_disk" "monitoring_data_disk" {
  name  = "${var.instance_name}-data"
  type  = "pd-standard"
  zone  = var.zone
  size  = var.disk_size
  
  labels = merge(var.tags, {
    purpose = "monitoring-data"
  })
}

# Cloud-init configuration with NixOS
data "template_file" "nixos_config" {
  template = file("${path.module}/templates/configuration.nix.tpl")
  
  vars = {
    hostname              = var.hostname
    ssh_public_key        = var.ssh_public_key
    domain               = var.domain
    grafana_admin_password = var.grafana_admin_password
    grafana_secret_key   = var.grafana_secret_key
    acme_email           = var.acme_email
    tailscale_auth_key   = var.tailscale_auth_key
    oracle_node_ip       = var.oracle_node_ip
    pi_node_ip           = var.pi_node_ip
  }
}

# Compute instance - monitoring server (always-free e2-micro)
resource "google_compute_instance" "monitoring_vm" {
  name         = var.instance_name
  machine_type = var.machine_type
  zone         = var.zone

  tags = ["monitoring-vm"]

  boot_disk {
    initialize_params {
      image = "projects/${var.nixos_image_project}/global/images/family/${var.nixos_image_family}"
      size  = 10 # Boot disk (separate from data disk)
      type  = "pd-standard"
    }
  }

  # Attach data disk
  attached_disk {
    source = google_compute_disk.monitoring_data_disk.id
  }

  network_interface {
    network    = var.network_name
    subnetwork = var.subnet_name

    access_config {
      nat_ip = var.enable_static_ip ? google_compute_address.monitoring_ip[0].address : null
    }
  }

  metadata = {
    user-data = data.template_file.nixos_config.rendered
    ssh-keys  = "nixos:${var.ssh_public_key}"
  }

  service_account {
    scopes = ["cloud-platform"]
  }

  allow_stopping_for_update = true

  labels = merge(var.tags, {
    environment = "always-free"
    provider    = "gcp"
    managed-by  = "terraform"
    role        = "monitoring"
  })
}
