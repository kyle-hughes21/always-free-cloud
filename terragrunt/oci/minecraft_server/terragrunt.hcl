# Minecraft Server Workload Configuration

terraform {
  source = "../../../modules/oci/minecraft_server"
}

# Use local backend
remote_state {
  backend = "local"
  config = {
    path = "${get_terragrunt_dir()}/terraform.tfstate"
  }
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite"
  }
}

dependency "compute" {
  config_path = "../compute_base"
  skip_outputs = true
  mock_outputs = {
    nsg_id                  = "ocid1.networksecuritygroup.oc1.mock"
    primary_instance_id     = "ocid1.instance.oc1.mock"
    primary_public_ip       = "1.2.3.4"
    primary_private_ip      = "10.0.1.10"
    instance_public_ips     = ["1.2.3.4"]
    instance_count          = 1
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan"]
}

inputs = {
  # Enable/Disable this workload
  enabled = tobool(get_env("MINECRAFT_ENABLED", "false"))
  
  # Compute dependencies
  compartment_id            = get_env("TF_VAR_compartment_id", "")
  nsg_id                    = dependency.compute.outputs.nsg_id
  primary_instance_id       = dependency.compute.outputs.primary_instance_id
  primary_instance_public_ip = dependency.compute.outputs.primary_public_ip
  ssh_private_key_path      = get_env("TF_VAR_private_key_path", "~/.ssh/id_rsa")
  
  # Minecraft Configuration
  server_name     = get_env("MINECRAFT_SERVER_NAME", "atm10-server")
  modpack_version = get_env("MINECRAFT_MODPACK_VERSION", "5.4")
  server_jar_url  = get_env("MINECRAFT_SERVER_JAR_URL", "https://mediafilez.forgecdn.net/files/6051/396/ServerFiles-5.4.zip")
  min_memory      = get_env("MINECRAFT_MIN_MEMORY", "4G")
  max_memory      = get_env("MINECRAFT_MAX_MEMORY", "20G")
  
  # Network
  game_ip_addresses    = split(",", get_env("MINECRAFT_GAME_IPS", "0.0.0.0/0"))
  additional_tcp_ports = []
  additional_udp_ports = []
  
  # Server Properties
  server_properties = {
    "motd"                = get_env("MINECRAFT_MOTD", "ATM10 on Oracle Cloud")
    "max-players"         = get_env("MINECRAFT_MAX_PLAYERS", "20")
    "view-distance"       = get_env("MINECRAFT_VIEW_DISTANCE", "10")
    "simulation-distance" = get_env("MINECRAFT_SIMULATION_DISTANCE", "10")
    "difficulty"          = get_env("MINECRAFT_DIFFICULTY", "normal")
    "pvp"                 = get_env("MINECRAFT_PVP", "true")
    "white-list"          = get_env("MINECRAFT_WHITELIST", "false")
  }
  
  # Operators
  ops_list = get_env("MINECRAFT_OPS", "") != "" ? [
    for op in split(";", get_env("MINECRAFT_OPS", "")) : {
      uuid  = split(",", op)[0]
      name  = split(",", op)[1]
      level = tonumber(split(",", op)[2])
    } if op != ""
  ] : []
  
  # Backups
  enable_backups        = tobool(get_env("MINECRAFT_ENABLE_BACKUPS", "true"))
  backup_schedule       = get_env("MINECRAFT_BACKUP_SCHEDULE", "0 3 * * *")
  backup_retention_days = tonumber(get_env("MINECRAFT_BACKUP_RETENTION_DAYS", "30"))
  
  # Optional
  tailscale_auth_key            = get_env("TAILSCALE_AUTH_KEY", "")
  enable_auto_shutdown          = tobool(get_env("MINECRAFT_AUTO_SHUTDOWN", "false"))
  auto_shutdown_timeout_minutes = tonumber(get_env("MINECRAFT_AUTO_SHUTDOWN_TIMEOUT", "30"))
}
