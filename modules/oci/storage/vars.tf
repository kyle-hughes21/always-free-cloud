# modules/oci/storage/variables.tf

variable "compartment_id" {
  description = "Oracle Cloud compartment ID"
  type        = string
}

variable "availability_domain" {
  description = "Availability domain for storage resources"
  type        = string
}

variable "public_subnet_id" {
  description = "Public subnet ID for load balancer"
  type        = string
}

variable "control_plane_private_ip" {
  description = "Private IP of the k3s control plane"
  type        = string
}

variable "worker_private_ips" {
  description = "Private IPs of k3s worker nodes"
  type        = list(string)
  default     = []
}

variable "storage_count" {
  description = "Number of additional storage volumes to create"
  type        = number
  default     = 2
}

variable "volume_size" {
  description = "Size of each storage volume in GB"
  type        = number
  default     = 100
  
  validation {
    condition     = var.volume_size >= 50 && var.volume_size <= 200
    error_message = "Volume size must be between 50 and 200 GB for always-free tier."
  }
}

variable "bucket_name" {
  description = "Name for the object storage bucket"
  type        = string
  default     = "oracle-k3s-backup"
}

variable "object_storage_namespace" {
  description = "Object storage namespace (tenancy name)"
  type        = string
}

variable "cluster_name" {
  description = "Name of the k3s cluster"
  type        = string
  default     = "oracle-k3s"
}

# Legacy variables for backward compatibility (deprecated in tunnel architecture)
variable "ssl_certificate_id" {
  description = "SSL certificate ID (deprecated - Cloudflare Tunnel handles SSL)"
  type        = string
  default     = ""
}

variable "ssl_ca_certificate" {
  description = "SSL CA certificate (deprecated)"
  type        = string
  default     = ""
}

variable "ssl_private_key" {
  description = "SSL private key (deprecated)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "ssl_public_certificate" {
  description = "SSL public certificate (deprecated)"
  type        = string
  default     = ""
}
