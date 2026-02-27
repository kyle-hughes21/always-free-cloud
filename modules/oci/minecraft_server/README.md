# OCI Minecraft Server Module - All the Mods 10 (ATM10)

This Terraform module deploys a complete Minecraft modded server running **All the Mods 10** (ATM10) on Oracle Cloud Infrastructure's Always Free tier. It provides automated setup, backup management, and monitoring capabilities.

## Features

- ✅ **Always Free Tier Optimized** - Runs on OCI's 4 vCPU, 24GB RAM free tier
- ✅ **All the Mods 10** - Latest ATM10 modpack (500+ mods, NeoForge 1.21.1)
- ✅ **Automated Setup** - Complete server installation via cloud-init
- ✅ **Automatic Backups** - Scheduled backups to OCI Object Storage
- ✅ **Systemd Management** - Easy server control with systemd
- ✅ **Security Hardened** - Firewall configured, minimal attack surface
- ✅ **Tailscale Integration** - Optional private network access
- ✅ **Optimized JVM** - Aikar's flags for best modded server performance
- ✅ **Flexible Configuration** - Customizable server.properties and operators

## Architecture

```
┌─────────────────────────────────────────────┐
│  Oracle Cloud Free Tier                     │
│  ┌────────────────────────────────────────┐ │
│  │  VM.Standard.A1.Flex                   │ │
│  │  - 4 vCPU (ARM64)                      │ │
│  │  - 24GB RAM                            │ │
│  │  - 100GB Boot Volume                   │ │
│  │  ┌──────────────────────────────────┐ │ │
│  │  │  ATM10 Minecraft Server          │ │ │
│  │  │  - NeoForge 21.1.85              │ │ │
│  │  │  - Minecraft 1.21.1              │ │ │
│  │  │  - 500+ Mods                     │ │ │
│  │  │  - Systemd Service               │ │ │
│  │  └──────────────────────────────────┘ │ │
│  └────────────────────────────────────────┘ │
│         │                                    │
│         ├─► Port 25565 (Minecraft)          │
│         ├─► Port 22 (SSH Management)        │
│         └─► Tailscale (Optional)            │
└─────────────────────────────────────────────┘
         │
         ├─► OCI Object Storage Bucket
         │   └─► Automated Backups
         │   └─► Mod Sync (Optional)
         │
         └─► Public IP / Tailscale
             └─► Player Access
```

## Requirements

### Accounts & Services
- **Oracle Cloud** account (free tier)
- **Tailscale** account (optional, for private access)
- Valid **Minecraft** account (for players to connect)

### Terraform Providers
- `oracle/oci` >= 5.0.0
- `hashicorp/random` >= 3.5.0
- `hashicorp/template` >= 2.2.0

### Prerequisites
You must have the following resources already created:
- OCI Compartment
- VCN (Virtual Cloud Network)
- Public Subnet
- SSH Key Pair

## Quick Start

### Basic Usage

```hcl
module "minecraft_server" {
  source = "./modules/oci/minecraft_server"

  # Required: OCI Configuration
  compartment_id = var.compartment_id
  vcn_id         = module.network.vcn_id
  subnet_id      = module.network.public_subnet_id
  ssh_public_key = var.ssh_public_key

  # Server Configuration
  server_name        = "atm10-server"
  modpack_version    = "5.4"  # Latest ATM10 version
  
  # Resource Allocation (Free Tier Max)
  instance_ocpu      = 4
  instance_memory_gb = 24
  boot_volume_size_gb = 100

  # Minecraft Memory Allocation
  min_memory = "4G"
  max_memory = "20G"  # Leave 4GB for OS

  # Network Access
  admin_ip_addresses = ["1.2.3.4/32"]  # Your IP for SSH
  game_ip_addresses  = ["0.0.0.0/0"]   # Public access

  # Backups
  enable_backups        = true
  backup_schedule       = "0 3 * * *"  # Daily at 3 AM
  backup_retention_days = 30

  tags = {
    Environment = "gaming"
    Project     = "minecraft"
  }
}
```

### With Tailscale (Private Access)

```hcl
module "minecraft_server" {
  source = "./modules/oci/minecraft_server"

  # ... basic config ...

  # Tailscale Integration
  tailscale_auth_key = var.tailscale_auth_key

  # Restrict access to Tailscale network only
  game_ip_addresses = [
    "100.64.0.0/10"  # Tailscale CGNAT range
  ]
}
```

### With Custom Server Settings

```hcl
module "minecraft_server" {
  source = "./modules/oci/minecraft_server"

  # ... basic config ...

  # Custom server.properties overrides
  server_properties = {
    "motd"                = "My Custom ATM10 Server!"
    "max-players"         = "10"
    "view-distance"       = "12"
    "simulation-distance" = "8"
    "difficulty"          = "hard"
    "pvp"                 = "false"
    "white-list"          = "true"
  }

  # Server operators
  ops_list = [
    {
      uuid  = "069a79f4-44e9-4726-a5be-fca90e38aaf5"
      name  = "Notch"
      level = 4
    }
  ]

  # Additional ports (e.g., for voice chat mods)
  additional_udp_ports = [24454]  # Simple Voice Chat
}
```

## Variables

### Required Variables

| Variable | Type | Description |
|----------|------|-------------|
| `compartment_id` | string | OCI compartment OCID |
| `vcn_id` | string | VCN OCID from network module |
| `subnet_id` | string | Public subnet OCID |
| `ssh_public_key` | string | SSH public key for instance access |

### Instance Configuration

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `server_name` | string | `"minecraft-atm10"` | Display name for the server |
| `availability_domain` | string | `""` | Availability domain (auto-selected if empty) |
| `instance_ocpu` | number | `4` | OCPUs to allocate (1-4 for free tier) |
| `instance_memory_gb` | number | `24` | Memory in GB (max 24 for free tier) |
| `boot_volume_size_gb` | number | `100` | Boot volume size in GB (50-200) |

### Minecraft Configuration

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `minecraft_version` | string | `"1.21.1"` | Minecraft version |
| `modpack_name` | string | `"All the Mods 10"` | Modpack name |
| `modpack_version` | string | `"5.4"` | ATM10 version to install |
| `server_jar_url` | string | Latest ATM10 URL | Server files download URL |
| `min_memory` | string | `"4G"` | Minimum Java heap size |
| `max_memory` | string | `"20G"` | Maximum Java heap size |
| `server_properties` | map(string) | `{}` | Custom server.properties overrides |
| `ops_list` | list(object) | `[]` | List of server operators |

### Network Security

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `admin_ip_addresses` | list(string) | `["0.0.0.0/0"]` | IPs allowed SSH access |
| `game_ip_addresses` | list(string) | `["0.0.0.0/0"]` | IPs allowed game access |
| `additional_tcp_ports` | list(number) | `[]` | Extra TCP ports to open |
| `additional_udp_ports` | list(number) | `[]` | Extra UDP ports to open |

### Backup Configuration

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `enable_backups` | bool | `true` | Enable automatic backups |
| `backup_schedule` | string | `"0 3 * * 5"` | Cron schedule for backups |
| `backup_retention_days` | number | `30` | Days to keep backups |

### Optional Integrations

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `tailscale_auth_key` | string | `""` | Tailscale auth key for private network |
| `enable_auto_shutdown` | bool | `false` | Auto-shutdown when idle (future) |
| `auto_shutdown_timeout_minutes` | number | `30` | Inactivity timeout (future) |

## Outputs

| Output | Description |
|--------|-------------|
| `instance_id` | Instance OCID |
| `public_ip` | Server public IP address |
| `server_address` | Full connection address (IP:port) |
| `ssh_connection` | SSH connection string |
| `backup_bucket_name` | Backup bucket name |
| `management_commands` | Helpful management commands |

## Server Management

### Connect to Server

```bash
# SSH into server
ssh ubuntu@<public_ip>

# View outputs for connection info
terraform output
```

### Service Management

```bash
# Check server status
sudo systemctl status minecraft

# View live logs
sudo journalctl -u minecraft -f

# Restart server
sudo systemctl restart minecraft

# Stop server
sudo systemctl stop minecraft

# Start server
sudo systemctl start minecraft
```

### Backup Management

```bash
# Create manual backup
sudo /opt/minecraft/scripts/backup.sh

# List available backups
oci os object list --bucket-name <bucket-name> --prefix "backups/"

# Restore from backup
sudo /opt/minecraft/scripts/restore_backup.sh world_backup_20240101_030000.tar.gz

# View backup logs
tail -f /var/log/minecraft-backup.log
```

### Mod Management

```bash
# Sync mods from object storage
sudo /opt/minecraft/scripts/mod_refresh.sh

# Upload new mods to bucket
oci os object put --bucket-name <bucket-name> \
  --name "mods/my-new-mod.jar" \
  --file /path/to/mod.jar

# Then sync on server
sudo /opt/minecraft/scripts/mod_refresh.sh
sudo systemctl restart minecraft
```

### File Locations

```
/opt/minecraft/
├── server/              # Minecraft server directory
│   ├── world/          # Main world
│   ├── mods/           # Installed mods
│   ├── config/         # Mod configurations
│   ├── server.properties
│   ├── ops.json
│   └── whitelist.json
├── scripts/            # Management scripts
│   ├── backup.sh
│   ├── restore_backup.sh
│   └── mod_refresh.sh
├── backups/            # Temporary backup storage
└── oci_facts.sh        # Environment configuration
```

## Performance Tuning

### Memory Allocation

For **All the Mods 10**, we recommend:

- **4 vCPU, 24GB RAM** (Free Tier Max):
  - `min_memory = "4G"`
  - `max_memory = "20G"` (leave 4GB for OS)

- **Small player count** (1-5 players):
  - `min_memory = "2G"`
  - `max_memory = "16G"`

### JVM Flags

The module uses **Aikar's optimized flags** by default, which are excellent for modded servers. These are pre-configured in the cloud-init template.

### View Distance

For large modpacks like ATM10:

```hcl
server_properties = {
  "view-distance"       = "8"   # Lower for better performance
  "simulation-distance" = "6"   # Recommended: 6-8
}
```

## Troubleshooting

### Server Won't Start

```bash
# Check logs
sudo journalctl -u minecraft -n 100

# Common issues:
# 1. Out of memory - reduce max_memory
# 2. Port already in use - check netstat
# 3. Corrupt world - restore from backup
```

### Connection Issues

```bash
# Check if server is listening
sudo netstat -tulpn | grep 25565

# Check firewall
sudo ufw status

# Test from outside
telnet <public_ip> 25565
```

### Performance Issues

```bash
# Check system resources
htop

# View Java memory usage
sudo -u minecraft jcmd $(pgrep -f minecraft) VM.native_memory summary

# Check TPS in-game
/forge tps
```

### Backup Failures

```bash
# Check OCI CLI authentication
oci os bucket list --compartment-id <compartment-id>

# View backup logs
tail -f /var/log/minecraft-backup.log

# Manual backup test
sudo /opt/minecraft/scripts/backup.sh
```

## Cost Analysis

### Oracle Cloud Free Tier

This module is designed to run **completely free** on OCI:

| Resource | Free Tier Limit | Module Usage | Cost |
|----------|-----------------|--------------|------|
| **Compute** | 4 OCPU, 24GB RAM (ARM) | 4 OCPU, 24GB | $0 |
| **Storage** | 200GB Block Storage | 100GB | $0 |
| **Object Storage** | 20GB | ~5GB (backups) | $0 |
| **Bandwidth** | 10TB/month | <1TB typically | $0 |
| **Public IP** | 2 IPs | 1 IP | $0 |

**Total Monthly Cost: $0** ✅

### Upgrading Beyond Free Tier

If you need more resources:

- **Additional OCPU/RAM**: ~$0.015/hr per OCPU
- **Extra Storage**: ~$0.0255/GB/month
- **Backup Storage**: ~$0.0255/GB/month (first 20GB free)

## Security Best Practices

1. **Restrict SSH Access**:
   ```hcl
   admin_ip_addresses = ["YOUR.IP.ADDRESS/32"]
   ```

2. **Use Tailscale for Private Access**:
   - More secure than public IP
   - No DDoS risk
   - Free for personal use

3. **Enable Whitelist**:
   ```hcl
   server_properties = {
     "white-list" = "true"
   }
   ```

4. **Regular Backups**:
   - Keep automated backups enabled
   - Test restore process periodically

5. **Monitor Server Logs**:
   ```bash
   sudo journalctl -u minecraft -f
   ```

## Updating the Server

### Update ATM10 Version

1. Change `modpack_version` in your Terraform config
2. Update `server_jar_url` if needed
3. Apply changes:
   ```bash
   terraform apply
   ```
4. SSH into server and reboot:
   ```bash
   sudo reboot
   ```

### Manual Update

```bash
# SSH into server
ssh ubuntu@<public_ip>

# Stop server
sudo systemctl stop minecraft

# Backup current installation
sudo /opt/minecraft/scripts/backup.sh

# Download new version
cd /tmp
wget -O atm10-new.zip "NEW_VERSION_URL"
sudo unzip -o atm10-new.zip -d /opt/minecraft/server

# Fix permissions
sudo chown -R minecraft:minecraft /opt/minecraft/server

# Start server
sudo systemctl start minecraft
```

## Contributing

Improvements and bug fixes welcome! Key areas:

- Auto-shutdown when no players online
- Automated mod updates
- Better monitoring integration
- Multi-server support

## License

Part of the **always-free-cloud** project - MIT License

## Acknowledgments

- **ATM Team** - For the amazing All the Mods 10 modpack
- **Oracle Cloud** - For the generous always-free tier
- **NeoForge** - For the mod loader
- **Aikar** - For the optimized JVM flags

## Support

- **Issues**: Open an issue in the main repository
- **ATM10 Wiki**: https://www.curseforge.com/minecraft/modpacks/all-the-mods-10
- **NeoForge Docs**: https://docs.neoforged.net/

---

**Ready to play?** Deploy your server and connect at `<public_ip>:25565`! 🎮