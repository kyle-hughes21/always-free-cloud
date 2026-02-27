include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../modules/gcp/network"
}

inputs = {
  project_id = get_env("GCP_PROJECT_ID", "your-gcp-project")
  region     = get_env("GCP_REGION", "us-central1")
  zone       = get_env("GCP_ZONE", "us-central1-a")
  
  # Network configuration
  network_name      = "always-free-monitoring"
  subnet_name       = "monitoring-subnet"
  subnet_cidr       = "10.1.0.0/24"
  home_network_cidr = get_env("HOME_NETWORK_CIDR", "192.168.1.0/24")
}
