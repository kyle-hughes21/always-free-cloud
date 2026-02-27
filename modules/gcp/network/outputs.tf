output "project_id" {
  description = "GCP Project ID"
  value       = var.project_id
}

output "region" {
  description = "GCP Region"
  value       = var.region
}

output "zone" {
  description = "GCP Zone"  
  value       = var.zone
}

output "network_name" {
  description = "Name of the VPC network"
  value       = google_compute_network.monitoring_network.name
}

output "network_id" {
  description = "ID of the VPC network"
  value       = google_compute_network.monitoring_network.id
}

output "subnet_name" {
  description = "Name of the subnet"
  value       = google_compute_subnetwork.monitoring_subnet.name
}

output "subnet_id" {
  description = "ID of the subnet"
  value       = google_compute_subnetwork.monitoring_subnet.id
}