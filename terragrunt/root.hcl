# Always-Free Multi-Cloud OpenTofu + Terragrunt Configuration
#
# This file holds only the *cross-cutting* config: state backend +
# inputs common to every leaf module. Cloud-specific provider and
# versions blocks live in per-cloud parent configs (e.g.
# terragrunt/oci/oci.hcl) so Kubernetes-only modules like charts/ are
# not forced to include the oci provider.
#
# State backend: GCS. Terragrunt auto-creates the bucket on first run
# (built-in behavior of the gcs remote_state block, alongside s3).
#
# Required env (sourced from fetch-secrets.sh or run gcloud
# application-default login once on the machine):
#   GCP_PROJECT_ID
#   GOOGLE_APPLICATION_CREDENTIALS  (path to a service-account JSON)
# Optional overrides:
#   GCS_BUCKET_NAME    default: always-free-tfstate
#   GCS_LOCATION       default: us-central1

terraform_binary             = "tofu"
terraform_version_constraint  = "1.6.2"
terragrunt_version_constraint = "0.86.2"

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

# Common inputs every module receives. Cloud-specific inputs (OCI
# tenancy/user/etc.) live in per-cloud parent configs.
inputs = {
  home_ip         = get_env("HOME_IP", "0.0.0.0/0")
  instance_prefix = get_env("INSTANCE_PREFIX", "free")
}
