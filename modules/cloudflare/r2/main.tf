# Cloudflare R2 Backup Module
# Free tier: 10GB storage, 1M Class A operations/month, 10M Class B operations/month

terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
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

# R2 Bucket for backups
resource "cloudflare_r2_bucket" "backups" {
  account_id = var.account_id
  name       = "${var.bucket_name}-${random_id.bucket_suffix.hex}"
  location   = var.location
}

# R2 Bucket for application data
resource "cloudflare_r2_bucket" "app_data" {
  count      = var.enable_app_data_bucket ? 1 : 0
  account_id = var.account_id
  name       = "${var.bucket_name}-app-data-${random_id.bucket_suffix.hex}"
  location   = var.location
}

# R2 Bucket for media/assets
resource "cloudflare_r2_bucket" "media" {
  count      = var.enable_media_bucket ? 1 : 0
  account_id = var.account_id
  name       = "${var.bucket_name}-media-${random_id.bucket_suffix.hex}"
  location   = var.location
}

# R2 Bucket for logs
resource "cloudflare_r2_bucket" "logs" {
  count      = var.enable_logs_bucket ? 1 : 0
  account_id = var.account_id
  name       = "${var.bucket_name}-logs-${random_id.bucket_suffix.hex}"
  location   = var.location
}
