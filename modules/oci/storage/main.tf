# Oracle Cloud Storage Resources for Always-Free Infrastructure

terraform {
  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

# Random suffix for unique bucket naming
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# Additional block storage volumes (within always-free 200GB total)
resource "oci_core_volume" "free_storage" {
  count               = var.storage_count
  availability_domain = var.availability_domain
  compartment_id      = var.compartment_id
  display_name        = "free-storage-${count.index + 1}"
  size_in_gbs         = var.volume_size

  freeform_tags = {
    Environment = "always-free"
    Purpose     = "additional-storage"
  }
}

# Object storage bucket for backups
resource "oci_objectstorage_bucket" "backup" {
  compartment_id = var.compartment_id
  name           = "${var.bucket_name}-${random_id.bucket_suffix.hex}"
  namespace      = var.object_storage_namespace

  # Always-free tier includes 20GB object storage
  access_type = "NoPublicAccess"

  versioning = "Enabled"

  freeform_tags = {
    Environment = "always-free"
    Purpose     = "backup-storage"
  }
}

# Pre-authenticated request for backup access
resource "oci_objectstorage_preauthrequest" "backup_access" {
  namespace    = var.object_storage_namespace
  bucket       = oci_objectstorage_bucket.backup.name
  name         = "backup-access-${random_id.bucket_suffix.hex}"
  access_type  = "AnyObjectWrite"
  time_expires = timeadd(timestamp(), "168h") # 7 days

  depends_on = [oci_objectstorage_bucket.backup]
}

# Load balancer for internal traffic only (no public HTTP/HTTPS)
# Traffic now routes through Cloudflare Tunnel
resource "oci_load_balancer_load_balancer" "free" {
  compartment_id = var.compartment_id
  display_name   = "k3s-internal-lb"
  shape          = "flexible"

  shape_details {
    minimum_bandwidth_in_mbps = 10
    maximum_bandwidth_in_mbps = 10
  }

  subnet_ids = [var.public_subnet_id]

  freeform_tags = {
    Environment = "always-free"
    Purpose     = "internal-load-balancer"
  }
}

# Backend set for internal k3s health checks
resource "oci_load_balancer_backend_set" "k3s_health" {
  name             = "k3s-health-check"
  load_balancer_id = oci_load_balancer_load_balancer.free.id
  policy           = "ROUND_ROBIN"

  health_checker {
    protocol            = "TCP"
    port                = 22
    interval_ms         = 10000
    timeout_in_millis   = 3000
    retries             = 3
  }
}

# Backend set for SSH access (still needed for management)
resource "oci_load_balancer_backend_set" "ssh" {
  name             = "ssh-backend"
  load_balancer_id = oci_load_balancer_load_balancer.free.id
  policy           = "ROUND_ROBIN"

  health_checker {
    protocol            = "TCP"
    port                = 22
    interval_ms         = 10000
    timeout_in_millis   = 3000
    retries             = 3
  }
}

# Control plane backend for health checks
resource "oci_load_balancer_backend" "control_plane_health" {
  backendset_name  = oci_load_balancer_backend_set.k3s_health.name
  load_balancer_id = oci_load_balancer_load_balancer.free.id
  ip_address       = var.control_plane_private_ip
  port             = 22
  backup           = false
  drain            = false
  offline          = false
  weight           = 1
}

# Worker backends for health checks
resource "oci_load_balancer_backend" "workers_health" {
  count            = length(var.worker_private_ips)
  backendset_name  = oci_load_balancer_backend_set.k3s_health.name
  load_balancer_id = oci_load_balancer_load_balancer.free.id
  ip_address       = var.worker_private_ips[count.index]
  port             = 22
  backup           = false
  drain            = false
  offline          = false
  weight           = 1
}

# SSH listener for management access
resource "oci_load_balancer_listener" "ssh" {
  load_balancer_id         = oci_load_balancer_load_balancer.free.id
  name                     = "ssh-listener"
  default_backend_set_name = oci_load_balancer_backend_set.ssh.name
  port                     = 22
  protocol                 = "TCP"
}

# Note: HTTP/HTTPS listeners removed - traffic now routes through Cloudflare Tunnel
# Professional URLs remain the same but now use Cloudflare's global edge network
# Benefits: DDoS protection, CDN, zero public IP exposure
