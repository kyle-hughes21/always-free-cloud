# Helm Charts + raw manifests deployed onto the k3s cluster.
# Requires k3s to already be running (run scripts/install-k3s.sh first).
# Reads the kubeconfig at $KUBECONFIG_PATH (default ~/.kube/oci-config).

include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/oci/charts"
}

# Use local backend for state.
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

inputs = {
  enabled              = true
  namespace            = "selfhosted"
  create_storage_class = true
  kubeconfig_path      = get_env("KUBECONFIG_PATH", pathexpand("~/.kube/oci-config"))

  # OCI auth for the in-cluster CCM/CSI driver. Sourced from
  # fetch-secrets.sh which exports TF_VAR_* from Bitwarden.
  enable_oci_ccm       = true
  oci_tenancy_ocid     = get_env("TF_VAR_tenancy_ocid", "")
  oci_user_ocid        = get_env("TF_VAR_user_ocid", "")
  oci_compartment_ocid = get_env("TF_VAR_compartment_id", "")
  oci_region           = get_env("TF_VAR_region", "us-ashburn-1")
  oci_fingerprint      = get_env("TF_VAR_fingerprint", "")
  oci_private_key_path = get_env("TF_VAR_private_key_path", "")
  oci_vcn_ocid         = get_env("TF_VAR_vcn_ocid", "")

  # Applications.
  enable_couchdb = tobool(get_env("ENABLE_COUCHDB", "true"))
}
