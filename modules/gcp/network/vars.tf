variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP Region (must be us-central1, us-west1, or us-east1 for free tier)"
  type        = string
  default     = "us-central1"

  validation {
    condition = contains([
      "us-central1",
      "us-west1",
      "us-east1"
    ], var.region)
    error_message = "Region must be us-central1, us-west1, or us-east1 for free tier eligibility."
  }
}

variable "zone" {
  description = "GCP Zone"
  type        = string
  default     = "us-central1-a"
}

variable "network_name" {
  description = "Name of the VPC network"
  type        = string
  default     = "always-free-monitoring"
}

variable "subnet_name" {
  description = "Name of the subnet"
  type        = string
  default     = "monitoring-subnet"
}

variable "subnet_cidr" {
  description = "CIDR block for the subnet"
  type        = string
  default     = "10.1.0.0/24"
}

variable "home_network_cidr" {
  description = "Your home network CIDR (e.g., 192.168.1.0/24)"
  type        = string

  validation {
    condition     = can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}/[0-9]{1,2}$", var.home_network_cidr))
    error_message = "Home network CIDR must be in valid format (e.g., 192.168.1.0/24)."
  }
}
