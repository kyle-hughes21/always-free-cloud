# vars.tf - Base Compute Module Variables

variable "compartment_id" {
  description = "OCI compartment ID"
  type        = string
}

variable "vcn_id" {
  description = "VCN ID"
  type        = string
}

variable "subnet_id" {
  description = "Subnet ID"
  type        = string
}

variable "ssh_public_key" {
  description = "SSH public key for instance access"
  type        = string
}

variable "availability_domain" {
  description = "Availability domain (auto-selected if empty)"
  type        = string
  default     = ""
}

variable "instance_name_prefix" {
  description = "Prefix for instance names"
  type        = string
  default     = "oci-instance"
}

variable "instance_count" {
  description = "Number of instances to create"
  type        = number
  default     = 1
  validation {
    condition     = var.instance_count >= 1 && var.instance_count <= 4
    error_message = "Instance count must be between 1 and 4 for free tier."
  }
}

variable "total_ocpu" {
  description = "Total OCPUs across all instances (max 4 for free tier)"
  type        = number
  default     = 4
  validation {
    condition     = var.total_ocpu >= 1 && var.total_ocpu <= 4
    error_message = "Total OCPU must be between 1 and 4 for free tier."
  }
}

variable "total_memory_gb" {
  description = "Total memory in GB across all instances (max 24 for free tier)"
  type        = number
  default     = 24
  validation {
    condition     = var.total_memory_gb >= 1 && var.total_memory_gb <= 24
    error_message = "Total memory must be between 1 and 24 GB for free tier."
  }
}

variable "total_storage_gb" {
  description = "Total storage in GB across all instances (max 200 for free tier)"
  type        = number
  default     = 200
  validation {
    condition     = var.total_storage_gb >= 50 && var.total_storage_gb <= 200
    error_message = "Total storage must be between 50 and 200 GB for free tier."
  }
}

variable "assign_public_ip" {
  description = "Assign public IP to instances"
  type        = bool
  default     = true
}

variable "admin_ip_addresses" {
  description = "List of IP addresses allowed SSH access"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "cloud_init_script" {
  description = "Cloud-init script (optional)"
  type        = string
  default     = ""
}

variable "tags" {
  description = "Freeform tags to apply to resources"
  type        = map(string)
  default     = {}
}

variable "enable_k3s_rules" {
  description = "Open NSG ports needed by a k3s cluster on these instances (TCP 6443 from admin IPs, all-protocol intra-NSG)."
  type        = bool
  default     = false
}
