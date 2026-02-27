# outputs.tf - Minecraft Server Workload Outputs

output "enabled" {
  description = "Whether Minecraft server is enabled"
  value       = var.enabled
}

output "server_name" {
  description = "Minecraft server name"
  value       = var.server_name
}

output "server_address" {
  description = "Minecraft connection address"
  value       = var.enabled ? "${var.primary_instance_public_ip}:25565" : null
}

output "backup_bucket_name" {
  description = "Backup bucket name"
  value       = var.enabled && var.enable_backups ? oci_objectstorage_bucket.minecraft_backups[0].name : null
}

output "management_commands" {
  description = "Server management commands"
  value = var.enabled ? {
    ssh            = "ssh ubuntu@${var.primary_instance_public_ip}"
    restart        = "sudo systemctl restart minecraft"
    stop           = "sudo systemctl stop minecraft"
    start          = "sudo systemctl start minecraft"
    status         = "sudo systemctl status minecraft"
    logs           = "sudo journalctl -u minecraft -f"
    create_backup  = "sudo /opt/minecraft/scripts/backup.sh"
    restore_backup = "sudo /opt/minecraft/scripts/restore_backup.sh <name>"
  } : null
}
