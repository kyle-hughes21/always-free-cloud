include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/oci/network"
}

inputs = {
  # Basic Configuration
  compartment_id      = get_env("TF_VAR_compartment_id", "")
  tenancy_ocid        = get_env("TF_VAR_tenancy_ocid", "")
  user_ocid           = get_env("TF_VAR_user_ocid", "")
  fingerprint         = get_env("TF_VAR_fingerprint", "")
  private_key_path    = get_env("TF_VAR_private_key_path", "")
  region              = get_env("TF_VAR_region", "us-ashburn-1")

  # Network Configuration
  vcn_name            = "always-free-vcn"
  vcn_cidr            = "10.0.0.0/16"
  public_subnet_cidr  = "10.0.1.0/24"
  private_subnet_cidr = "10.0.10.0/24"

  # NAT Gateway (disabled - free tier limit)
  enable_nat_gateway = false

  # VPN Configuration (disabled)
  enable_vpn         = false
  home_public_ip     = get_env("HOME_IP", "")
  home_network_cidrs = ["192.168.1.0/24", "10.0.0.0/8"]

  # Tailscale Configuration (disabled)
  enable_tailscale        = false
  tailscale_auth_key      = get_env("TF_VAR_tailscale_auth_key", "")
  tailscale_network_cidrs = ["100.64.0.0/10"]  # Tailscale CGNAT range
  ssh_public_key          = get_env("TF_VAR_ssh_public_key", "")

  tags = {
    Environment = "always-free"
    Project     = "home-lab"
    Owner       = "self-hosted"
  }
}
