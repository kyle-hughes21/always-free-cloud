# modules/gcp/compute/variables.tf - Enhanced for Multi-Cloud Monitoring
variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP Region"
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "GCP Zone"
  type        = string
  default     = "us-central1-a"
}

variable "network_name" {
  description = "Name of the VPC network"
  type        = string
}

variable "subnet_name" {
  description = "Name of the subnet"
  type        = string
}

variable "instance_name" {
  description = "Name of the compute instance"
  type        = string
  default     = "monitoring-gcp"
}

variable "machine_type" {
  description = "Machine type for the instance"
  type        = string
  default     = "e2-micro"
}

variable "hostname" {
  description = "Hostname for the instance"
  type        = string
  default     = "monitoring-gcp"
}

variable "domain" {
  description = "Domain name for monitoring services (e.g., yourdomain.com)"
  type        = string
}

variable "grafana_admin_password" {
  description = "Admin password for Grafana"
  type        = string
  sensitive   = true
}

variable "grafana_secret_key" {
  description = "Secret key for Grafana"
  type        = string
  sensitive   = true
}

variable "acme_email" {
  description = "Email for ACME/Let's Encrypt certificates"
  type        = string
}

variable "tailscale_auth_key" {
  description = "Tailscale auth key for machine registration"
  type        = string
  sensitive   = true
}

variable "oracle_node_ip" {
  description = "Primary Oracle Cloud node IP for monitoring (control plane)"
  type        = string
}

variable "oracle_node_ips" {
  description = "List of Oracle Cloud node IPs for monitoring (all k3s nodes)"
  type        = list(string)
  default     = []
}

variable "ssh_public_key" {
  description = "SSH public key for access"
  type        = string
}

variable "disk_size" {
  description = "Size of persistent disk in GB"
  type        = number
  default     = 30

  validation {
    condition     = var.disk_size >= 10 && var.disk_size <= 100
    error_message = "Disk size must be between 10 and 100 GB."
  }
}

variable "enable_static_ip" {
  description = "Whether to create a static IP address"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Additional tags to apply to resources"
  type        = map(string)
  default     = {
    purpose = "monitoring"
    tier    = "always-free"
  }
}

variable "nixos_image_family" {
  description = "NixOS image family to use"
  type        = string
  default     = "nixos-23-11"
}

variable "nixos_image_project" {
  description = "Project containing NixOS images"
  type        = string
  default     = "nixos-cloud"
}

# Enhanced monitoring configuration
variable "monitoring_retention_days" {
  description = "Number of days to retain monitoring data"
  type        = number
  default     = 15
  
  validation {
    condition     = var.monitoring_retention_days >= 7 && var.monitoring_retention_days <= 30
    error_message = "Monitoring retention must be between 7 and 30 days for always-free tier."
  }
}

variable "enable_kubernetes_monitoring" {
  description = "Enable Kubernetes API and application monitoring"
  type        = bool
  default     = true
}

variable "cloudflare_api_token" {
  description = "Cloudflare API token for tunnel management (optional)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "monitoring_basic_auth_password" {
  description = "Password for basic auth on Prometheus endpoint (defaults to grafana_admin_password)"
  type        = string
  default     = ""
  sensitive   = true
}