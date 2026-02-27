# Fly.io Module Variables

variable "organization" {
  description = "Fly.io organization slug"
  type        = string
}

variable "app_name" {
  description = "Base name for Fly.io applications"
  type        = string
  default     = "edge-node"
}

variable "node_count" {
  description = "Number of edge nodes to deploy (max 3 for free tier)"
  type        = number
  default     = 3
  
  validation {
    condition     = var.node_count >= 1 && var.node_count <= 3
    error_message = "Node count must be between 1 and 3 for always-free tier."
  }
}

variable "regions" {
  description = "Fly.io regions for edge deployment (e.g., ['iad', 'fra', 'sin'])"
  type        = list(string)
  default     = ["iad", "ams", "syd"]  # US East, Europe, Asia-Pacific
  
  validation {
    condition     = length(var.regions) >= 1 && length(var.regions) <= 3
    error_message = "Must specify 1-3 regions for free tier deployment."
  }
}

variable "primary_region" {
  description = "Primary region for database and persistent services"
  type        = string
  default     = "iad"
}

variable "docker_image" {
  description = "Docker image to deploy (should include Tailscale sidecar)"
  type        = string
  default     = "flyio/nginx:latest"
}

variable "internal_port" {
  description = "Internal port the application listens on"
  type        = number
  default     = 8080
}

variable "environment_variables" {
  description = "Environment variables for the application"
  type        = map(string)
  default     = {}
  sensitive   = true
}

variable "tailscale_auth_key" {
  description = "Tailscale auth key for mesh networking"
  type        = string
  sensitive   = true
}

variable "primary_backend_url" {
  description = "URL of primary backend (OCI k3s cluster)"
  type        = string
  default     = ""
}

variable "enable_persistent_storage" {
  description = "Enable persistent volumes (uses free tier 3GB quota)"
  type        = bool
  default     = false
}

variable "volume_size_gb" {
  description = "Size of persistent volume per node in GB"
  type        = number
  default     = 1
  
  validation {
    condition     = var.volume_size_gb >= 1 && var.volume_size_gb <= 3
    error_message = "Total volumes must not exceed 3GB for free tier."
  }
}

variable "mount_path" {
  description = "Mount path for persistent volume"
  type        = string
  default     = "/data"
}

variable "enable_postgres" {
  description = "Deploy Postgres database (outside free tier, but $1.94/month)"
  type        = bool
  default     = false
}

variable "postgres_password" {
  description = "PostgreSQL password"
  type        = string
  default     = ""
  sensitive   = true
}

variable "enable_redis" {
  description = "Deploy Redis for caching (uses Upstash free tier)"
  type        = bool
  default     = false
}

variable "allocate_ipv4" {
  description = "Allocate IPv4 addresses (free tier includes IPv6, IPv4 is $2/month per IP)"
  type        = bool
  default     = false
}

variable "use_case" {
  description = "Deployment use case (edge-cache, api-gateway, cdn, read-replica)"
  type        = string
  default     = "edge-cache"
  
  validation {
    condition     = contains(["edge-cache", "api-gateway", "cdn", "read-replica"], var.use_case)
    error_message = "Use case must be one of: edge-cache, api-gateway, cdn, read-replica."
  }
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default = {
    provider = "flyio"
    tier     = "always-free"
    managed  = "terraform"
  }
}
