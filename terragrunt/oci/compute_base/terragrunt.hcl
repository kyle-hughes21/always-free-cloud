# Base Compute Module Configuration
# Source credentials: source ../../.env

include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "oci" {
  path = find_in_parent_folders("oci.hcl")
}

terraform {
  source = "../../../modules/oci/compute_base"
}

dependency "network" {
  config_path = "../network"
  mock_outputs = {
    vcn_id           = "ocid1.vcn.oc1.mock"
    public_subnet_id = "ocid1.subnet.oc1.mock"
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
}

inputs = {
  # Required OCI Configuration
  compartment_id = get_env("TF_VAR_compartment_id", "")
  vcn_id         = dependency.network.outputs.vcn_id
  subnet_id      = dependency.network.outputs.public_subnet_id
  ssh_public_key = get_env("TF_VAR_ssh_public_key", "")

  # Instance Configuration
  availability_domain  = get_env("TF_VAR_availability_domain", "")
  instance_name_prefix = get_env("INSTANCE_NAME_PREFIX", "oci-free")
  instance_count       = tonumber(get_env("INSTANCE_COUNT", "1"))

  # Free Tier Resources (distributed across instances)
  total_ocpu       = tonumber(get_env("TOTAL_OCPU", "4"))
  total_memory_gb  = tonumber(get_env("TOTAL_MEMORY_GB", "24"))
  total_storage_gb = tonumber(get_env("TOTAL_STORAGE_GB", "100"))

  # Network
  assign_public_ip    = tobool(get_env("ASSIGN_PUBLIC_IP", "true"))
  admin_ip_addresses  = split(",", get_env("HOME_IP", "0.0.0.0/0"))

  # Optional cloud-init (empty by default, workload modules add their own)
  cloud_init_script = get_env("CLOUD_INIT_SCRIPT", "")

  # Open NSG ports for k3s. K3s itself is installed by scripts/install-k3s.sh
  # via k3sup — this just makes sure the kube API and intra-cluster traffic
  # can reach the nodes.
  enable_k3s_rules = tobool(get_env("K3S_ENABLED", "true"))

  tags = {
    Environment = get_env("ENVIRONMENT", "free-tier")
    ManagedBy   = "terragrunt"
  }
}
