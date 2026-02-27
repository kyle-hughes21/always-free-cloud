# vars.tf - Minecraft Server Workload Variables

variable "enabled" {
  description = "Enable Minecraft server workload"
  type        = bool
  default     = false
}

variable "compartment_id" {
  description = "OCI compartment ID"
  type        = string
}

variable "nsg_id" {
  description = "Network Security Group ID from compute module"
  type        = string
}

variable "primary_instance_id" {
  description = "Primary instance ID from compute module"
  type        = string
}

variable "primary_instance_public_ip" {
  description = "Primary instance public IP from compute module"
  type        = string
}

variable "ssh_private_key_path" {
  description = "Path to SSH private key for provisioning"
  type        = string
}

# Minecraft Configuration
variable "server_name" {
  description = "Minecraft server name"
  type        = string
  default     = "atm10-server"
}

variable "minecraft_version" {
  description = "Minecraft version"
  type        = string
  default     = "1.21.1"
}

variable "modpack_name" {
  description = "Modpack name"
  type        = string
  default     = "All the Mods 10"
}

variable "modpack_version" {
  description = "Modpack version"
  type        = string
  default     = "5.4"
}

variable "server_jar_url" {
  description = "Server JAR download URL"
  type        = string
  default     = "https://mediafilez.forgecdn.net/files/6051/396/ServerFiles-5.4.zip"
}

variable "min_memory" {
  description = "Minimum Java heap size"
  type        = string
  default     = "4G"
}

variable "max_memory" {
  description = "Maximum Java heap size"
  type        = string
  default     = "20G"
}

variable "server_properties" {
  description = "Server properties overrides"
  type        = map(string)
  default     = {}
}

variable "ops_list" {
  description = "List of server operators"
  type = list(object({
    uuid  = string
    name  = string
    level = number
  }))
  default = []
}

# Network Configuration
variable "game_ip_addresses" {
  description = "IPs allowed to connect to Minecraft"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "additional_tcp_ports" {
  description = "Additional TCP ports to open"
  type        = list(number)
  default     = []
}

variable "additional_udp_ports" {
  description = "Additional UDP ports to open"
  type        = list(number)
  default     = []
}

# Backup Configuration
variable "enable_backups" {
  description = "Enable automatic backups"
  type        = bool
  default     = true
}

variable "backup_schedule" {
  description = "Cron schedule for backups"
  type        = string
  default     = "0 3 * * *"
}

variable "backup_retention_days" {
  description = "Days to retain backups"
  type        = number
  default     = 30
}

# Optional Features
variable "tailscale_auth_key" {
  description = "Tailscale auth key"
  type        = string
  default     = ""
  sensitive   = true
}

variable "enable_auto_shutdown" {
  description = "Enable auto-shutdown when idle"
  type        = bool
  default     = false
}

variable "auto_shutdown_timeout_minutes" {
  description = "Minutes of inactivity before shutdown"
  type        = number
  default     = 30
}
