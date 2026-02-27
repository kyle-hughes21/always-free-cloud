terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

# Network resources
resource "google_compute_network" "monitoring_network" {
  name                    = var.network_name
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "monitoring_subnet" {
  name          = var.subnet_name
  ip_cidr_range = var.subnet_cidr
  region        = var.region
  network       = google_compute_network.monitoring_network.id
}

# Firewall rules
resource "google_compute_firewall" "allow_ssh" {
  name    = "allow-ssh"
  network = google_compute_network.monitoring_network.name

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["monitoring-vm"]
}

resource "google_compute_firewall" "allow_http_https" {
  name    = "allow-http-https"
  network = google_compute_network.monitoring_network.name

  allow {
    protocol = "tcp"
    ports    = ["80", "443"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["monitoring-vm"]
}

resource "google_compute_firewall" "allow_home_network" {
  name    = "allow-home-network"
  network = google_compute_network.monitoring_network.name

  allow {
    protocol = "tcp"
    ports    = ["80", "443", "3000", "3001", "9090"] # Grafana, Uptime Kuma, Prometheus
  }

  source_ranges = [var.home_network_cidr]
  target_tags   = ["monitoring-vm"]
}

resource "google_compute_firewall" "allow_tailscale" {
  name    = "allow-tailscale"
  network = google_compute_network.monitoring_network.name

  allow {
    protocol = "udp"
    ports    = ["41641"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["monitoring-vm"]
}
