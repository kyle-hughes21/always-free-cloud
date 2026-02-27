# vars.tf - K3s Workload Variables

variable "enabled" {
  description = "Enable k3s workload"
  type        = bool
  default     = false
}

variable "nsg_id" {
  description = "Network Security Group ID from compute module"
  type        = string
}

variable "primary_instance_id" {
  description = "Primary instance ID from compute module"
  type        = string
}

variable "primary_instance_public_ip" {
  description = "Primary instance public IP from compute module"
  type        = string
}

variable "primary_instance_private_ip" {
  description = "Primary instance private IP from compute module"
  type        = string
}

variable "instance_public_ips" {
  description = "All instance public IPs from compute module"
  type        = list(string)
}

variable "instance_count" {
  description = "Number of instances (from compute module)"
  type        = number
}

variable "ssh_private_key_path" {
  description = "Path to SSH private key for provisioning"
  type        = string
}

variable "cluster_name" {
  description = "K3s cluster name"
  type        = string
  default     = "oracle-k3s"
}

variable "tailscale_auth_key" {
  description = "Tailscale auth key"
  type        = string
  default     = ""
  sensitive   = true
}
