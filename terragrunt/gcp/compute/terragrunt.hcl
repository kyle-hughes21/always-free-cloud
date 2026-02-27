include "root" {
  path = find_in_parent_folders("root.hcl")
}

dependency "network" {
  config_path = "../network"
}

# Get Oracle Cloud monitoring targets
dependency "oracle_compute" {
  config_path = "../../oci/compute"
  
  # Make this dependency optional since Oracle Cloud might not be deployed yet
  skip_outputs = true
  mock_outputs = {
    control_plane_public_ip = "10.0.1.10"
    worker_public_ips = ["10.0.1.11", "10.0.1.12"]
  }
}

terraform {
  source = "../../modules/gcp/compute"
}

inputs = {
  project_id = dependency.network.outputs.project_id
  region     = dependency.network.outputs.region
  zone       = dependency.network.outputs.zone
  
  # Network configuration
  network_name    = dependency.network.outputs.network_name
  subnet_name     = dependency.network.outputs.subnet_name
  
  # Instance configuration for monitoring hub
  instance_name = "monitoring-hub"
  machine_type  = "e2-micro"  # Always-free tier
  hostname      = "monitoring-hub"
  
  # Domain and monitoring configuration
  domain = get_env("DOMAIN", "yourdomain.com")
  
  # Enhanced monitoring settings
  monitoring_retention_days = 15
  enable_kubernetes_monitoring = true
  
  # Security credentials (from environment or Bitwarden)
  grafana_admin_password = get_env("GRAFANA_ADMIN_PASSWORD", "changeme-secure-password")
  grafana_secret_key     = get_env("GRAFANA_SECRET_KEY", "changeme-secret-key")
  acme_email            = get_env("ACME_EMAIL", "admin@yourdomain.com")
  tailscale_auth_key    = get_env("TAILSCALE_AUTH_KEY", "")
  cloudflare_api_token  = get_env("CLOUDFLARE_API_TOKEN", "")
  
  # Oracle Cloud monitoring targets (primary is control plane)
  oracle_node_ip = dependency.oracle_compute.outputs.control_plane_public_ip
  oracle_node_ips = concat(
    [dependency.oracle_compute.outputs.control_plane_public_ip],
    dependency.oracle_compute.outputs.worker_public_ips
  )
  
  # SSH configuration
  ssh_public_key = get_env("SSH_PUBLIC_KEY", "")
  
  # Disk configuration optimized for monitoring
  disk_size = 30        # Full always-free tier allocation
  enable_static_ip = true
  
  # Tagging for organization
  tags = {
    purpose      = "multi-cloud-monitoring"
    tier         = "always-free"
    monitored_by = "prometheus"
    access_via   = "tailscale-cloudflare"
  }
}
