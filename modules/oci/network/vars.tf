variable "compartment_id" {
  description = "The OCID of the compartment"
  type        = string
}

variable "tenancy_ocid" {
  description = "The OCID of the tenancy"
  type        = string
}

variable "user_ocid" {
  description = "The OCID of the user"
  type        = string
}

variable "fingerprint" {
  description = "The fingerprint of the public key"
  type        = string
}

variable "private_key_path" {
  description = "The path to the private key file"
  type        = string
}

variable "region" {
  description = "The OCI region"
  type        = string
  default     = "us-phoenix-1"
}

variable "vcn_name" {
  description = "Name of the VCN"
  type        = string
  default     = "always-free-vcn"
}

variable "vcn_cidr" {
  description = "CIDR block for the VCN"
  type        = string
  default     = "10.0.0.0/16"
}

variable "enable_nat_gateway" {
  description = "Enable NAT gateway (may require service limit increase)"
  type        = bool
  default     = false
}

variable "vcn_dns_label" {
  description = "DNS label for the VCN"
  type        = string
  default     = "alwaysfree"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_subnet_cidr" {
  description = "CIDR block for the private subnet"
  type        = string
  default     = "10.0.10.0/24"
}

variable "enable_vpn" {
  description = "Enable VPN connection to home network"
  type        = bool
  default     = false
}

variable "home_public_ip" {
  description = "Public IP address of your home network"
  type        = string
  default     = ""
}

variable "home_network_cidrs" {
  description = "List of CIDR blocks for your home network"
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Freeform tags to apply to resources"
  type        = map(string)
  default = {
    Environment = "always-free"
    Project     = "home-lab"
  }
}

# Tailscale Configuration
variable "enable_tailscale" {
  description = "Enable Tailscale subnet router for network connectivity"
  type        = bool
  default     = false
}

variable "tailscale_auth_key" {
  description = "Tailscale authentication key (should be a reusable key with subnet router capability)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "tailscale_network_cidrs" {
  description = "List of CIDR blocks accessible via Tailscale network"
  type        = list(string)
  default     = ["100.64.0.0/10"] # Default Tailscale CGNAT range
}

variable "tailscale_image_id" {
  description = "Custom image OCID for Tailscale router (optional, will use Ubuntu if not specified)"
  type        = string
  default     = ""
}

variable "ssh_public_key" {
  description = "SSH public key for instance access"
  type        = string
  default     = ""
}
