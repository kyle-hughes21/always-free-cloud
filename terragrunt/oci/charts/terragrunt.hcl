# Helm Charts + raw manifests deployed onto the k3s cluster.
# Requires k3s to already be running (run scripts/install-k3s.sh first).
# Reads the kubeconfig at $KUBECONFIG_PATH (default ~/.kube/oci-config).

include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../modules/oci/charts"
}

# VCN OCID is an output of the network module, not a Bitwarden secret.
dependency "network" {
  config_path = "../network"

  mock_outputs = {
    vcn_id = "ocid1.vcn.oc1.mock"
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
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
  oci_vcn_ocid         = dependency.network.outputs.vcn_id

  # Applications.
  enable_couchdb = tobool(get_env("ENABLE_COUCHDB", "true"))

  # Cloudflare Tunnel — provides public HTTPS ingress without opening
  # ports on the OCI VM. Required env vars sourced from fetch-secrets:
  #   TF_VAR_cloudflare_account_id, TF_VAR_cloudflare_zone_id,
  #   CLOUDFLARE_API_TOKEN (read by the cloudflare provider).
  enable_cloudflared    = tobool(get_env("ENABLE_CLOUDFLARED", "true"))
  cloudflare_account_id = get_env("TF_VAR_cloudflare_account_id", "")
  cloudflare_zone_id    = get_env("TF_VAR_cloudflare_zone_id", "")
  cloudflare_tunnel_name = get_env("CLOUDFLARE_TUNNEL_NAME", "oci-k3s")

  cloudflared_ingress = {
    "couchdb.hugheshome.org" = "http://couchdb-svc-couchdb.databases.svc.cluster.local:5984"
  }
}
