# Fly.io Module Outputs

output "app_names" {
  description = "Names of deployed Fly.io applications"
  value       = [for app in fly_app.edge_nodes : app.name]
}

output "app_hostnames" {
  description = "Hostnames of deployed applications"
  value       = [for app in fly_app.edge_nodes : app.hostname]
}

output "regions" {
  description = "Deployed regions"
  value       = var.regions
}

output "ipv4_addresses" {
  description = "IPv4 addresses (if allocated)"
  value       = var.allocate_ipv4 ? [for ip in fly_ip.edge_ipv4 : ip.address] : []
}

output "ipv6_addresses" {
  description = "IPv6 addresses"
  value       = [for ip in fly_ip.edge_ipv6 : ip.address]
}

output "volume_ids" {
  description = "Persistent volume IDs"
  value       = var.enable_persistent_storage ? [for vol in fly_volume.persistent : vol.id] : []
}

output "postgres_hostname" {
  description = "PostgreSQL hostname (if enabled)"
  value       = var.enable_postgres ? fly_app.postgres[0].hostname : ""
}

output "redis_hostname" {
  description = "Redis hostname (if enabled)"
  value       = var.enable_redis ? fly_app.redis[0].hostname : ""
}

output "deployment_summary" {
  description = "Summary of Fly.io deployment"
  value = {
    nodes             = var.node_count
    regions           = var.regions
    total_memory_mb   = var.node_count * 256
    total_storage_gb  = var.enable_persistent_storage ? var.node_count * var.volume_size_gb : 0
    use_case          = var.use_case
    postgres_enabled  = var.enable_postgres
    redis_enabled     = var.enable_redis
  }
}
