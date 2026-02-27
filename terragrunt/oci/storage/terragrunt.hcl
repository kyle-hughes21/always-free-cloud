include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/oci/storage"
}

dependency "network" {
  config_path = "../network"
}

dependency "compute" {
  config_path = "../compute"
}

inputs = {
  compartment_id            = get_env("TF_VAR_compartment_id", "")
  availability_domain       = get_env("TF_VAR_availability_domain", "")
  cluster_name             = "oracle-k3s"
  namespace                = get_env("TF_VAR_namespace", "")
  public_subnet_id         = dependency.network.outputs.public_subnet_id
  control_plane_private_ip = dependency.compute.outputs.control_plane_private_ip
  worker_private_ips       = dependency.compute.outputs.worker_private_ips
}
