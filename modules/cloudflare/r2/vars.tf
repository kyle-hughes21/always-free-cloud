# Cloudflare R2 Module Variables

variable "account_id" {
  description = "Cloudflare account ID"
  type        = string
}

variable "bucket_name" {
  description = "Base name for R2 buckets"
  type        = string
  default     = "backups"
}

variable "location" {
  description = "R2 bucket location hint (auto, wnam, enam, weur, eeur, apac)"
  type        = string
  default     = "auto"
  
  validation {
    condition     = contains(["auto", "wnam", "enam", "weur", "eeur", "apac"], var.location)
    error_message = "Location must be one of: auto, wnam, enam, weur, eeur, apac."
  }
}

variable "enable_app_data_bucket" {
  description = "Create separate bucket for application data"
  type        = bool
  default     = false
}

variable "enable_media_bucket" {
  description = "Create separate bucket for media/assets"
  type        = bool
  default     = false
}

variable "enable_logs_bucket" {
  description = "Create separate bucket for logs"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default = {
    provider = "cloudflare"
    purpose  = "backups"
    tier     = "always-free"
  }
}
