output "block_volume_ids" {
  description = "IDs of the created block volumes"
  value       = oci_core_volume.free_storage[*].id
}

output "object_storage_bucket_name" {
  description = "Name of the object storage bucket"
  value       = oci_objectstorage_bucket.backup.name
}

output "object_storage_namespace" {
  description = "Object storage namespace"
  value       = oci_objectstorage_bucket.backup.namespace
}

output "backup_preauthrequest_uri" {
  description = "Pre-authenticated request URI for backup bucket"
  value       = oci_objectstorage_preauthrequest.backup_access.access_uri
  sensitive   = true
}

output "load_balancer_id" {
  description = "ID of the load balancer"
  value       = oci_load_balancer_load_balancer.free.id
}

output "load_balancer_ip" {
  description = "IP address of the load balancer"
  value       = oci_load_balancer_load_balancer.free.ip_addresses
}

output "load_balancer_url" {
  description = "URL of the load balancer"
  value       = "http://${oci_load_balancer_load_balancer.free.ip_addresses[0]}"
}
