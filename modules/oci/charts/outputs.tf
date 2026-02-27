# outputs.tf - Outputs for Charts Module

output "namespace" {
  description = "Kubernetes namespace for self-hosted applications"
  value       = var.enabled ? kubernetes_namespace.selfhosted[0].metadata[0].name : ""
}

output "storage_class_name" {
  description = "Name of the OCI block volume storage class"
  value       = var.enabled && var.create_storage_class ? kubernetes_storage_class.oci_bv[0].metadata[0].name : ""
}

# Infrastructure Charts

output "traefik_status" {
  description = "Traefik ingress controller installation status"
  value = {
    enabled   = var.enable_traefik
    installed = var.enabled && var.enable_traefik ? true : false
    name      = var.enabled && var.enable_traefik ? helm_release.traefik[0].name : ""
    namespace = var.enabled && var.enable_traefik ? helm_release.traefik[0].namespace : ""
    version   = var.enabled && var.enable_traefik ? helm_release.traefik[0].version : ""
  }
}

output "cert_manager_status" {
  description = "Cert Manager installation status"
  value = {
    enabled   = var.enable_cert_manager
    installed = var.enabled && var.enable_cert_manager ? true : false
    name      = var.enabled && var.enable_cert_manager ? helm_release.cert_manager[0].name : ""
    namespace = var.enabled && var.enable_cert_manager ? helm_release.cert_manager[0].namespace : ""
    version   = var.enabled && var.enable_cert_manager ? helm_release.cert_manager[0].version : ""
  }
}

output "ingress_nginx_status" {
  description = "NGINX Ingress Controller installation status"
  value = {
    enabled   = var.enable_ingress_nginx
    installed = var.enabled && var.enable_ingress_nginx ? true : false
    name      = var.enabled && var.enable_ingress_nginx ? helm_release.ingress_nginx[0].name : ""
    namespace = var.enabled && var.enable_ingress_nginx ? helm_release.ingress_nginx[0].namespace : ""
    version   = var.enabled && var.enable_ingress_nginx ? helm_release.ingress_nginx[0].version : ""
  }
}

output "postgresql_status" {
  description = "PostgreSQL database installation status"
  value = {
    enabled   = var.enable_postgresql
    installed = var.enabled && var.enable_postgresql ? true : false
    name      = var.enabled && var.enable_postgresql ? helm_release.postgresql[0].name : ""
    namespace = var.enabled && var.enable_postgresql ? helm_release.postgresql[0].namespace : ""
    version   = var.enabled && var.enable_postgresql ? helm_release.postgresql[0].version : ""
  }
}

# Monitoring Charts

output "grafana_agent_status" {
  description = "Grafana Agent installation status"
  value = {
    enabled   = var.enable_grafana_agent
    installed = var.enabled && var.enable_grafana_agent ? true : false
    name      = var.enabled && var.enable_grafana_agent ? helm_release.grafana_agent[0].name : ""
    namespace = var.enabled && var.enable_grafana_agent ? helm_release.grafana_agent[0].namespace : ""
    version   = var.enabled && var.enable_grafana_agent ? helm_release.grafana_agent[0].version : ""
  }
}

output "grafana_status" {
  description = "Grafana dashboard installation status"
  value = {
    enabled   = var.enable_grafana
    installed = var.enabled && var.enable_grafana ? true : false
    name      = var.enabled && var.enable_grafana ? helm_release.grafana[0].name : ""
    namespace = var.enabled && var.enable_grafana ? helm_release.grafana[0].namespace : ""
    version   = var.enabled && var.enable_grafana ? helm_release.grafana[0].version : ""
  }
}

# Application Charts

output "lubelogger_status" {
  description = "LubeLogger installation status"
  value = {
    enabled   = var.enable_lubelogger
    installed = var.enabled && var.enable_lubelogger ? true : false
    name      = var.enabled && var.enable_lubelogger ? helm_release.lubelogger[0].name : ""
    namespace = var.enabled && var.enable_lubelogger ? helm_release.lubelogger[0].namespace : ""
  }
}

output "audiobookshelf_status" {
  description = "Audiobookshelf installation status"
  value = {
    enabled   = var.enable_audiobookshelf
    installed = var.enabled && var.enable_audiobookshelf ? true : false
    name      = var.enabled && var.enable_audiobookshelf ? helm_release.audiobookshelf[0].name : ""
    namespace = var.enabled && var.enable_audiobookshelf ? helm_release.audiobookshelf[0].namespace : ""
  }
}

output "calibre_status" {
  description = "Calibre installation status"
  value = {
    enabled   = var.enable_calibre
    installed = var.enabled && var.enable_calibre ? true : false
    name      = var.enabled && var.enable_calibre ? helm_release.calibre[0].name : ""
    namespace = var.enabled && var.enable_calibre ? helm_release.calibre[0].namespace : ""
  }
}

# Summary

output "installed_charts" {
  description = "List of all installed Helm charts"
  value = compact([
    var.enabled && var.enable_traefik ? "traefik" : "",
    var.enabled && var.enable_cert_manager ? "cert-manager" : "",
    var.enabled && var.enable_ingress_nginx ? "ingress-nginx" : "",
    var.enabled && var.enable_postgresql ? "postgresql" : "",
    var.enabled && var.enable_grafana_agent ? "grafana-agent" : "",
    var.enabled && var.enable_grafana ? "grafana" : "",
    var.enabled && var.enable_lubelogger ? "lubelogger" : "",
    var.enabled && var.enable_audiobookshelf ? "audiobookshelf" : "",
    var.enabled && var.enable_calibre ? "calibre" : "",
  ])
}

output "charts_summary" {
  description = "Summary of installed charts by category"
  value = {
    infrastructure = compact([
      var.enabled && var.enable_traefik ? "traefik" : "",
      var.enabled && var.enable_cert_manager ? "cert-manager" : "",
      var.enabled && var.enable_ingress_nginx ? "ingress-nginx" : "",
      var.enabled && var.enable_postgresql ? "postgresql" : "",
    ])
    monitoring = compact([
      var.enabled && var.enable_grafana_agent ? "grafana-agent" : "",
      var.enabled && var.enable_grafana ? "grafana" : "",
    ])
    applications = compact([
      var.enabled && var.enable_lubelogger ? "lubelogger" : "",
      var.enabled && var.enable_audiobookshelf ? "audiobookshelf" : "",
      var.enabled && var.enable_calibre ? "calibre" : "",
    ])
  }
}
