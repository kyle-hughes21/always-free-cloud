# main.tf - Charts Module for K3s
# This module installs various Helm charts on top of an existing K3s cluster.
# Provider versions are declared in versions.tf — do not redeclare here.

# OCI Cloud Controller Manager + CSI driver
# Vendored from oracle/oci-cloud-controller-manager v1.34.2. Provides
# the blockvolume.csi.oraclecloud.com provisioner that backs the oci-bv
# storage class. Without this, oci-bv PVCs sit in Pending forever.
#
# K3s nodes must be started with --kubelet-arg=cloud-provider=external
# and --kubelet-arg=provider-id=<instance OCID>. Both flags are wired
# in scripts/install-k3s.sh.
locals {
  oci_ccm_manifest_dir = "${path.module}/manifests/oci-ccm-v1.34.2"

  oci_cloud_provider_yaml = var.enable_oci_ccm ? yamlencode({
    auth = {
      region                = var.oci_region
      tenancy               = var.oci_tenancy_ocid
      user                  = var.oci_user_ocid
      key                   = var.oci_private_key_path != "" ? file(pathexpand(var.oci_private_key_path)) : ""
      fingerprint           = var.oci_fingerprint
      useInstancePrincipals = false
    }
    compartment = var.oci_compartment_ocid
    vcn         = var.oci_vcn_ocid
    # No load balancer; cloudflared handles ingress. Empty subnet1 is
    # fine — the CCM only references this section when reconciling
    # Service type=LoadBalancer.
  }) : ""

  # Multi-doc YAML files split into individual documents for kubectl_manifest.
  # The ConfigMap defaults are non-critical (request limits, retry settings),
  # but they're referenced by the controller, so we apply them too.
  oci_ccm_manifests = var.enable_oci_ccm ? flatten([
    for f in [
      "oci-cloud-controller-manager-rbac.yaml",
      "oci-cloud-controller-manager.yaml",
      "oci-csi-node-rbac.yaml",
      "oci-csi-controller-driver.yaml",
      "oci-csi-node-driver.yaml",
      ] : [
      for doc in split("\n---\n", file("${local.oci_ccm_manifest_dir}/${f}")) :
      doc if length(trimspace(doc)) > 0
    ]
  ]) : []
}

resource "kubernetes_secret" "oci_cloud_provider_ccm" {
  count = var.enable_oci_ccm ? 1 : 0

  metadata {
    name      = "oci-cloud-controller-manager"
    namespace = "kube-system"
  }

  data = {
    "cloud-provider.yaml" = local.oci_cloud_provider_yaml
  }

  type = "Opaque"
}

resource "kubernetes_secret" "oci_cloud_provider_csi" {
  count = var.enable_oci_ccm ? 1 : 0

  metadata {
    name      = "oci-volume-provisioner"
    namespace = "kube-system"
  }

  data = {
    "cloud-provider.yaml" = local.oci_cloud_provider_yaml
  }

  type = "Opaque"
}

resource "kubectl_manifest" "oci_ccm" {
  for_each = {
    for idx, doc in local.oci_ccm_manifests : idx => doc
  }

  yaml_body         = each.value
  server_side_apply = true
  wait_for_rollout  = false
  apply_only        = false

  depends_on = [
    kubernetes_secret.oci_cloud_provider_ccm,
    kubernetes_secret.oci_cloud_provider_csi,
  ]
}

# Kubernetes namespace for self-hosted applications
resource "kubernetes_namespace" "selfhosted" {
  count = var.enabled ? 1 : 0

  metadata {
    name = var.namespace
    labels = {
      environment = "free-tier"
      purpose     = "self-hosted-apps"
      managed-by  = "terraform"
    }
  }
}

# Storage class for persistent volumes using OCI block storage.
# The provisioner blockvolume.csi.oraclecloud.com is supplied by the CCM/CSI
# manifests above — order matters or PVCs hang.
resource "kubernetes_storage_class" "oci_bv" {
  count = var.enabled && var.create_storage_class ? 1 : 0

  metadata {
    name = "oci-bv"
    annotations = {
      "storageclass.kubernetes.io/is-default-class" = "true"
    }
  }

  storage_provisioner    = "blockvolume.csi.oraclecloud.com"
  reclaim_policy         = "Retain"
  volume_binding_mode    = "WaitForFirstConsumer"
  allow_volume_expansion = true

  parameters = {
    fsType = "ext4"
  }

  depends_on = [kubectl_manifest.oci_ccm]
}

# Infrastructure Charts

# Traefik Ingress Controller
resource "helm_release" "traefik" {
  count      = var.enabled && var.enable_traefik ? 1 : 0
  name       = "traefik"
  repository = "https://traefik.github.io/charts"
  chart      = "traefik"
  namespace  = "traefik-system"
  version    = var.traefik_version

  create_namespace = true
  timeout          = var.helm_timeout

  values = var.traefik_values_override != "" ? [
    var.traefik_values_override
  ] : []

  depends_on = [kubernetes_namespace.selfhosted]
}

# Cert Manager for SSL certificates
resource "helm_release" "cert_manager" {
  count      = var.enabled && var.enable_cert_manager ? 1 : 0
  name       = "cert-manager"
  repository = "https://charts.jetstack.io"
  chart      = "cert-manager"
  namespace  = "cert-manager"
  version    = var.cert_manager_version

  create_namespace = true
  timeout          = var.helm_timeout

  set {
    name  = "installCRDs"
    value = "true"
  }

  values = var.cert_manager_values_override != "" ? [
    var.cert_manager_values_override
  ] : []
}

# NGINX Ingress Controller (alternative to Traefik)
resource "helm_release" "ingress_nginx" {
  count      = var.enabled && var.enable_ingress_nginx ? 1 : 0
  name       = "ingress-nginx"
  repository = "https://kubernetes.github.io/ingress-nginx"
  chart      = "ingress-nginx"
  namespace  = "ingress-nginx"
  version    = var.ingress_nginx_version

  create_namespace = true
  timeout          = var.helm_timeout

  values = var.ingress_nginx_values_file != "" ? [
    file(var.ingress_nginx_values_file)
    ] : var.ingress_nginx_values_override != "" ? [
    var.ingress_nginx_values_override
  ] : []
}

# PostgreSQL Database
resource "helm_release" "postgresql" {
  count      = var.enabled && var.enable_postgresql ? 1 : 0
  name       = "postgresql"
  repository = "https://charts.bitnami.com/bitnami"
  chart      = "postgresql"
  namespace  = kubernetes_namespace.selfhosted[0].metadata[0].name
  version    = var.postgresql_version

  timeout = var.helm_timeout

  values = var.postgresql_values_file != "" ? [
    file(var.postgresql_values_file)
    ] : var.postgresql_values_override != "" ? [
    var.postgresql_values_override
  ] : []

  depends_on = [kubernetes_namespace.selfhosted]
}

# Monitoring Charts

# Grafana Agent for metrics collection
resource "helm_release" "grafana_agent" {
  count      = var.enabled && var.enable_grafana_agent ? 1 : 0
  name       = "grafana-agent"
  repository = "https://grafana.github.io/helm-charts"
  chart      = "grafana-agent"
  namespace  = "monitoring"
  version    = var.grafana_agent_version

  create_namespace = true
  timeout          = var.helm_timeout

  values = var.grafana_agent_values_file != "" ? [
    file(var.grafana_agent_values_file)
    ] : var.grafana_agent_values_override != "" ? [
    var.grafana_agent_values_override
  ] : []
}

# Grafana Dashboard
resource "helm_release" "grafana" {
  count      = var.enabled && var.enable_grafana ? 1 : 0
  name       = "grafana"
  repository = "https://grafana.github.io/helm-charts"
  chart      = "grafana"
  namespace  = kubernetes_namespace.selfhosted[0].metadata[0].name
  version    = var.grafana_version

  timeout = var.helm_timeout

  values = var.grafana_values_override != "" ? [
    var.grafana_values_override
  ] : []

  depends_on = [kubernetes_namespace.selfhosted]
}

# Application Charts

# LubeLogger - Vehicle maintenance tracker
resource "helm_release" "lubelogger" {
  count     = var.enabled && var.enable_lubelogger ? 1 : 0
  name      = "lubelogger"
  namespace = kubernetes_namespace.selfhosted[0].metadata[0].name
  chart     = "${path.module}/helm-charts/lubelogger"

  timeout = var.helm_timeout

  values = var.lubelogger_values_file != "" ? [
    file(var.lubelogger_values_file)
    ] : fileexists("${path.module}/helm-charts/lubelogger/values.yaml") ? [
    file("${path.module}/helm-charts/lubelogger/values.yaml")
  ] : []

  depends_on = [kubernetes_namespace.selfhosted]
}

# Audiobookshelf - Audiobook and podcast server
resource "helm_release" "audiobookshelf" {
  count     = var.enabled && var.enable_audiobookshelf ? 1 : 0
  name      = "audiobookshelf"
  namespace = kubernetes_namespace.selfhosted[0].metadata[0].name
  chart     = "${path.module}/helm-charts/audiobookshelf"

  timeout = var.helm_timeout

  values = var.audiobookshelf_values_file != "" ? [
    file(var.audiobookshelf_values_file)
    ] : fileexists("${path.module}/helm-charts/audiobookshelf/values.yaml") ? [
    file("${path.module}/helm-charts/audiobookshelf/values.yaml")
  ] : []

  depends_on = [kubernetes_namespace.selfhosted]
}

# Calibre - Ebook library management
resource "helm_release" "calibre" {
  count     = var.enabled && var.enable_calibre ? 1 : 0
  name      = "calibre"
  namespace = kubernetes_namespace.selfhosted[0].metadata[0].name
  chart     = "${path.module}/helm-charts/calibre"

  timeout = var.helm_timeout

  values = var.calibre_values_file != "" ? [
    file(var.calibre_values_file)
    ] : fileexists("${path.module}/helm-charts/calibre/values.yaml") ? [
    file("${path.module}/helm-charts/calibre/values.yaml")
  ] : []

  depends_on = [kubernetes_namespace.selfhosted]
}

# CouchDB - Backing store for Obsidian Self-hosted LiveSync
resource "kubernetes_namespace" "databases" {
  count = var.enabled && var.enable_couchdb ? 1 : 0

  metadata {
    name = "databases"
    labels = {
      environment = "free-tier"
      managed-by  = "terraform"
    }
  }
}

resource "helm_release" "couchdb" {
  count      = var.enabled && var.enable_couchdb ? 1 : 0
  name       = "couchdb"
  namespace  = kubernetes_namespace.databases[0].metadata[0].name
  repository = "https://apache.github.io/couchdb-helm"
  chart      = "couchdb"
  version    = var.couchdb_chart_version

  timeout = var.helm_timeout

  values = [
    file("${path.module}/helm-charts/values/apps/couchdb.yaml")
  ]

  # Storage class must exist before the StatefulSet can bind a PVC.
  depends_on = [
    kubernetes_storage_class.oci_bv,
    kubectl_manifest.oci_ccm,
  ]
}

