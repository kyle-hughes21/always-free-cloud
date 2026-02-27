# Cloudflare R2 Module Outputs

output "backup_bucket_name" {
  description = "Name of the main backup bucket"
  value       = cloudflare_r2_bucket.backups.name
}

output "backup_bucket_id" {
  description = "ID of the main backup bucket"
  value       = cloudflare_r2_bucket.backups.id
}

output "app_data_bucket_name" {
  description = "Name of the app data bucket (if enabled)"
  value       = var.enable_app_data_bucket ? cloudflare_r2_bucket.app_data[0].name : ""
}

output "media_bucket_name" {
  description = "Name of the media bucket (if enabled)"
  value       = var.enable_media_bucket ? cloudflare_r2_bucket.media[0].name : ""
}

output "logs_bucket_name" {
  description = "Name of the logs bucket (if enabled)"
  value       = var.enable_logs_bucket ? cloudflare_r2_bucket.logs[0].name : ""
}

output "r2_endpoint" {
  description = "R2 endpoint for API access"
  value       = "https://${var.account_id}.r2.cloudflarestorage.com"
}

output "deployment_summary" {
  description = "Summary of R2 deployment"
  value = {
    main_bucket = cloudflare_r2_bucket.backups.name
    location    = var.location
    buckets = {
      backups   = true
      app_data  = var.enable_app_data_bucket
      media     = var.enable_media_bucket
      logs      = var.enable_logs_bucket
    }
  }
}
