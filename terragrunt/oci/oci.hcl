# OCI parent config — included by every module under terragrunt/oci/
# that creates OCI resources directly (network, compute_base, etc.).
# The charts module talks to Kubernetes, not OCI, and intentionally
# does NOT include this file: it ships its own versions.tf with the
# provider set it actually needs (helm, kubernetes, kubectl, cloudflare,
# random).
#
# Modules using this parent get the OCI provider injected and a
# versions.tf with oci/random/template providers. Standard inputs for
# OCI auth fields are also forwarded.

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
# Provider reads auth from ~/.oci/config or TF_VAR_* env vars set by
# scripts/fetch-secrets.sh.
provider "oci" {
}
EOF
}

generate "versions" {
  path      = "versions.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
terraform {
  required_version = ">= 1.6.0"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.1"
    }
    template = {
      source  = "hashicorp/template"
      version = "~> 2.2"
    }
  }
}
EOF
}

inputs = {
  tenancy_ocid     = get_env("TF_VAR_tenancy_ocid", "")
  user_ocid        = get_env("TF_VAR_user_ocid", "")
  fingerprint      = get_env("TF_VAR_fingerprint", "")
  private_key_path = get_env("TF_VAR_private_key_path", "")
  compartment_id   = get_env("TF_VAR_compartment_id", "")
  region           = get_env("TF_VAR_region", "us-ashburn-1")

  ssh_public_key     = get_env("TF_VAR_ssh_public_key", "")
  tailscale_auth_key = get_env("TAILSCALE_AUTH_KEY", "")
}
