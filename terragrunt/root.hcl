# Always-Free Multi-Cloud OpenTofu + Terragrunt Configuration
# Using Google Cloud Storage for remote state (Always Free tier)

terraform_binary = "tofu"
terraform_version_constraint  = "1.6.2"
terragrunt_version_constraint = "0.86.2"

# Configure Terragrunt to store tfstate in Google Cloud Storage
# Terragrunt will automatically create the bucket if it doesn't exist!
remote_state {
  backend = "gcs"
  config = {
    bucket   = get_env("GCS_BUCKET_NAME", "always-free-tfstate")
    prefix   = path_relative_to_include()
    project  = get_env("GCP_PROJECT_ID", "")
    location = get_env("GCS_LOCATION", "us-central1")
  }
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
}

# Generate provider blocks
generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
# Oracle Cloud Provider Configuration
# Provider reads configuration from:
# - ~/.oci/config file
# - Environment variables (TF_VAR_region, etc.)
provider "oci" {
}
EOF
}

# Generate versions file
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

# Configure common inputs for all modules
inputs = {
  # Oracle Cloud Infrastructure variables
  tenancy_ocid     = get_env("TF_VAR_tenancy_ocid", "")
  user_ocid        = get_env("TF_VAR_user_ocid", "")
  fingerprint      = get_env("TF_VAR_fingerprint", "")
  private_key_path = get_env("TF_VAR_private_key_path", "")
  compartment_id   = get_env("TF_VAR_compartment_id", "")
  region           = get_env("TF_VAR_region", "us-ashburn-1")

  # Common variables
  ssh_public_key     = get_env("TF_VAR_ssh_public_key", "")
  tailscale_auth_key = get_env("TAILSCALE_AUTH_KEY", "")
  home_ip            = get_env("HOME_IP", "0.0.0.0/0")
  instance_prefix    = get_env("INSTANCE_PREFIX", "free")
}
