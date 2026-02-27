# vars.tf - Variables for Charts Module

variable "enabled" {
  description = "Enable or disable the charts module"
  type        = bool
  default     = true
}

variable "namespace" {
  description = "Kubernetes namespace for self-hosted applications"
  type        = string
  default     = "selfhosted"
}

variable "create_storage_class" {
  description = "Create OCI block volume storage class"
  type        = bool
  default     = true
}

variable "helm_timeout" {
  description = "Timeout for Helm chart installations (in seconds)"
  type        = number
  default     = 600
}

variable "kubeconfig_path" {
  description = "Path to kubeconfig file"
  type        = string
  default     = "~/.kube/config"
}

# Infrastructure Charts

variable "enable_traefik" {
  description = "Enable Traefik ingress controller"
  type        = bool
  default     = false
}

variable "traefik_version" {
  description = "Traefik Helm chart version"
  type        = string
  default     = "25.0.0"
}

variable "traefik_values_override" {
  description = "Custom values YAML for Traefik"
  type        = string
  default     = ""
}

variable "enable_cert_manager" {
  description = "Enable Cert Manager for SSL certificates"
  type        = bool
  default     = false
}

variable "cert_manager_version" {
  description = "Cert Manager Helm chart version"
  type        = string
  default     = "v1.13.0"
}

variable "cert_manager_values_override" {
  description = "Custom values YAML for Cert Manager"
  type        = string
  default     = ""
}

variable "enable_ingress_nginx" {
  description = "Enable NGINX ingress controller"
  type        = bool
  default     = false
}

variable "ingress_nginx_version" {
  description = "NGINX Ingress Helm chart version"
  type        = string
  default     = "4.8.0"
}

variable "ingress_nginx_values_file" {
  description = "Path to custom values file for NGINX Ingress"
  type        = string
  default     = ""
}

variable "ingress_nginx_values_override" {
  description = "Custom values YAML for NGINX Ingress"
  type        = string
  default     = ""
}

variable "enable_postgresql" {
  description = "Enable PostgreSQL database"
  type        = bool
  default     = false
}

variable "postgresql_version" {
  description = "PostgreSQL Helm chart version"
  type        = string
  default     = "12.12.0"
}

variable "postgresql_values_file" {
  description = "Path to custom values file for PostgreSQL"
  type        = string
  default     = ""
}

variable "postgresql_values_override" {
  description = "Custom values YAML for PostgreSQL"
  type        = string
  default     = ""
}

# Monitoring Charts

variable "enable_grafana_agent" {
  description = "Enable Grafana Agent for metrics collection"
  type        = bool
  default     = false
}

variable "grafana_agent_version" {
  description = "Grafana Agent Helm chart version"
  type        = string
  default     = "0.32.0"
}

variable "grafana_agent_values_file" {
  description = "Path to custom values file for Grafana Agent"
  type        = string
  default     = ""
}

variable "grafana_agent_values_override" {
  description = "Custom values YAML for Grafana Agent"
  type        = string
  default     = ""
}

variable "enable_grafana" {
  description = "Enable Grafana dashboard"
  type        = bool
  default     = false
}

variable "grafana_version" {
  description = "Grafana Helm chart version"
  type        = string
  default     = "7.0.0"
}

variable "grafana_values_override" {
  description = "Custom values YAML for Grafana"
  type        = string
  default     = ""
}

# Application Charts

variable "enable_lubelogger" {
  description = "Enable LubeLogger vehicle maintenance tracker"
  type        = bool
  default     = false
}

variable "lubelogger_values_file" {
  description = "Path to custom values file for LubeLogger"
  type        = string
  default     = ""
}

variable "enable_audiobookshelf" {
  description = "Enable Audiobookshelf audiobook and podcast server"
  type        = bool
  default     = false
}

variable "audiobookshelf_values_file" {
  description = "Path to custom values file for Audiobookshelf"
  type        = string
  default     = ""
}

variable "enable_calibre" {
  description = "Enable Calibre ebook library management"
  type        = bool
  default     = false
}

variable "calibre_values_file" {
  description = "Path to custom values file for Calibre"
  type        = string
  default     = ""
}
