output "instance_name" {
  description = "Name of the created instance"
  value       = google_compute_instance.monitoring_vm.name
}

output "external_ip" {
  description = "External IP address of the instance"
  value       = google_compute_instance.monitoring_vm.network_interface[0].access_config[0].nat_ip
}

output "internal_ip" {
  description = "Internal IP address of the instance"
  value       = google_compute_instance.monitoring_vm.network_interface[0].network_ip
}

output "static_ip" {
  description = "Static IP address (if enabled)"
  value       = var.enable_static_ip ? google_compute_address.monitoring_ip[0].address : null
}

output "ssh_command" {
  description = "SSH command to connect to the instance"
  value       = "ssh nixos@${google_compute_instance.monitoring_vm.network_interface[0].access_config[0].nat_ip}"
}

output "service_urls" {
  description = "URLs for accessing monitoring services"
  value = {
    grafana      = "https://grafana-gcp.${var.domain}"
    uptime_kuma  = "https://uptime-gcp.${var.domain}"
    prometheus   = "http://${google_compute_instance.monitoring_vm.network_interface[0].network_ip}:9090" # Internal only
  }
}

output "monitoring_endpoints" {
  description = "Monitoring target endpoints"
  value = {
    oracle_node = "${var.oracle_node_ip}:9100"
    pi_node     = "${var.pi_node_ip}:9100"
    gcp_node    = "${google_compute_instance.monitoring_vm.network_interface[0].network_ip}:9100"
  }
}
