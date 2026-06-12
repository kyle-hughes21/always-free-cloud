# versions.tf - Terraform and Provider Version Constraints

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.0"
    }
    # alekc/kubectl is the maintained fork of gavinbunney/kubectl. Used for
    # multi-document raw YAML applies (e.g. the OCI CCM/CSI manifests),
    # which kubernetes_manifest cannot do without cluster access at plan time.
    kubectl = {
      source  = "alekc/kubectl"
      version = "~> 2.0"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}
