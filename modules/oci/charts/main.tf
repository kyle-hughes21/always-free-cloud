# main.tf - Charts Module for K3s
# This module installs various Helm charts on top of an existing K3s cluster

terraform {
  required_providers {
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.0"
    }
  }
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

# Storage class for persistent volumes using OCI block storage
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

