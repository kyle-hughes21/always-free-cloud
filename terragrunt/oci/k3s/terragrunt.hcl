# K3s Workload Configuration

terraform {
  source = "../../../modules/oci/k3s"
}

# Use local backend
remote_state {
  backend = "local"
  config = {
    path = "${get_terragrunt_dir()}/terraform.tfstate"
  }
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite"
  }
}

dependency "compute" {
  config_path = "../compute_base"
}

inputs = {
  # Enable/Disable this workload
  enabled = tobool(get_env("K3S_ENABLED", "false"))
  
  # Compute dependencies
  nsg_id                      = dependency.compute.outputs.nsg_id
  primary_instance_id         = dependency.compute.outputs.primary_instance_id
  primary_instance_public_ip  = dependency.compute.outputs.primary_public_ip
  primary_instance_private_ip = dependency.compute.outputs.primary_private_ip
  instance_public_ips         = dependency.compute.outputs.instance_public_ips
  instance_count              = dependency.compute.outputs.instance_count
  ssh_private_key_path        = get_env("TF_VAR_private_key_path", "~/.ssh/id_rsa")
  
  # K3s Configuration
  cluster_name       = get_env("K3S_CLUSTER_NAME", "oracle-k3s")
  tailscale_auth_key = get_env("TAILSCALE_AUTH_KEY", "")
}
