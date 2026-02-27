# Minecraft Server Deployment - Terragrunt Configuration

Deploy an **All the Mods 10** (ATM10) Minecraft server on Oracle Cloud's Always Free tier using Terragrunt and OpenTofu.

## Overview

This Terragrunt configuration deploys a complete modded Minecraft server running ATM10 with:

- ✅ **4 vCPU, 24GB RAM** (Oracle Cloud Always Free tier maximum)
- ✅ **Automated setup** via cloud-init
- ✅ **Automatic backups** to OCI Object Storage
- ✅ **Systemd service** management
- ✅ **Optional Tailscale** for private access
- ✅ **Firewall configured** with UFW
- ✅ **Optimized JVM** settings for modded servers

## Prerequisites

### Required Accounts
- **Oracle Cloud** account with Always Free tier
- **Minecraft** account (for players)

### Optional Accounts
- **Tailscale** account (for private network access)

### Required Tools

Install the following tools:

```bash
# macOS
brew install tofuenv tgenv
tofuenv install 1.6.2
tgenv install 0.86.2

# Linux (Ubuntu/Debian)
# Install OpenTofu
curl --proto '=https' --tlsv1.2 -fsSL https://get.opentofu.org/install-opentofu.sh | sh

# Install Terragrunt
wget https://github.com/gruntwork-io/terragrunt/releases/download/v0.86.2/terragrunt_linux_amd64
chmod +x terragrunt_linux_amd64
sudo mv terragrunt_linux_amd64 /usr/local/bin/terragrunt
```

### OCI Setup

1. **Create OCI Account**: https://cloud.oracle.com
2. **Set up API Keys**:
   ```bash
   mkdir -p ~/.oci
   cd ~/.oci
   openssl genrsa -out oci_api_key.pem 2048
   openssl rsa -pubout -in oci_api_key.pem -out oci_api_key_public.pem
   ```
3. **Add public key to OCI**:
   - Go to: User Settings → API Keys → Add API Key
   - Upload `oci_api_key_public.pem`
   - Save the fingerprint shown

4. **Get OCI IDs**:
   - **Tenancy OCID**: Profile → Tenancy → Copy OCID
   - **User OCID**: Profile → User Settings → Copy OCID
   - **Compartment OCID**: Identity → Compartments → Create or select → Copy OCID

5. **Get Object Storage Namespace**:
   ```bash
   oci os ns get
   ```

## Quick Start

### 1. Configure Environment

```bash
# Navigate to the minecraft_server directory
cd terragrunt/oci/minecraft_server

# Copy the example environment file
cp .env.example .env

# Edit .env with your values
nano .env
```

**Minimum required variables in `.env`:**

```bash
# OCI Authentication
export TF_VAR_tenancy_ocid="ocid1.tenancy.oc1..aaaaaaaXXXXX"
export TF_VAR_user_ocid="ocid1.user.oc1..aaaaaaaXXXXX"
export TF_VAR_fingerprint="aa:bb:cc:dd:ee:ff:00:11:22:33:44:55:66:77:88:99"
export TF_VAR_private_key_path="~/.oci/oci_api_key.pem"
export TF_VAR_compartment_id="ocid1.compartment.oc1..aaaaaaaXXXXX"
export TF_VAR_region="us-ashburn-1"

# OCI Object Storage
export OCI_NAMESPACE="your-namespace"

# SSH Access
export TF_VAR_ssh_public_key="ssh-rsa AAAAB3NzaC1yc2E..."

# Network Security
export HOME_IP="1.2.3.4/32"  # Your public IP
```

### 2. Deploy Network (First Time Only)

If you haven't deployed the network module yet:

```bash
# Deploy network first
cd ../network
source .env  # Use the same .env file
terragrunt init
terragrunt plan
terragrunt apply
```

### 3. Deploy Minecraft Server

```bash
# Return to minecraft_server directory
cd ../minecraft_server

# Load environment variables
source .env

# Initialize Terragrunt
terragrunt init

# Preview changes
terragrunt plan

# Deploy the server
terragrunt apply
```

The deployment takes **10-15 minutes** for initial setup.

### 4. Get Connection Information

```bash
# View outputs
terragrunt output

# Get server IP
terragrunt output -raw public_ip

# Get connection address
terragrunt output -raw server_address
```

### 5. Monitor Server Setup

```bash
# Get the public IP
SERVER_IP=$(terragrunt output -raw public_ip)

# SSH into server
ssh ubuntu@$SERVER_IP

# Watch server installation progress
sudo journalctl -u minecraft -f
```

Server is ready when you see: `[Server thread/INFO] [minecraft/MinecraftServer]: Done!`

## Server Management

### Connect to Server via SSH

```bash
# Load environment
source .env

# Get server IP
SERVER_IP=$(terragrunt output -raw public_ip)

# SSH into server
ssh ubuntu@$SERVER_IP
```

### Minecraft Service Commands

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

# View backup logs
tail -f /var/log/minecraft-backup.log

# List available backups
oci os object list --bucket-name $(terragrunt output -raw backup_bucket_name) --prefix "backups/"

# Restore from backup
sudo /opt/minecraft/scripts/restore_backup.sh world_backup_20240101_030000.tar.gz
```

### Server Configuration

```bash
# Edit server.properties
sudo nano /opt/minecraft/server/server.properties

# Edit ops (operators)
sudo nano /opt/minecraft/server/ops.json

# Edit whitelist
sudo nano /opt/minecraft/server/whitelist.json

# After editing, restart server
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
└── oci_facts.sh        # Environment configuration
```

## Configuration Options

### Custom Server Properties

Edit `.env` before deploying:

```bash
# Server MOTD
export MINECRAFT_MOTD="My Custom ATM10 Server!"

# Player limits
export MINECRAFT_MAX_PLAYERS="10"

# View/Simulation distance (lower = better performance)
export MINECRAFT_VIEW_DISTANCE="8"
export MINECRAFT_SIMULATION_DISTANCE="8"

# Difficulty: peaceful, easy, normal, hard
export MINECRAFT_DIFFICULTY="hard"

# PVP enabled/disabled
export MINECRAFT_PVP="false"

# Whitelist enabled/disabled
export MINECRAFT_WHITELIST="true"
```

### Add Server Operators

Get your Minecraft UUID from https://mcuuid.net/, then:

```bash
# Format: "uuid,name,level;uuid,name,level"
export MINECRAFT_OPS="069a79f4-44e9-4726-a5be-fca90e38aaf5,YourUsername,4"
```

Operator levels:
- **1**: Bypass spawn protection
- **2**: Use cheat commands (/give, /gamemode, etc.)
- **3**: Manage players (kick, ban)
- **4**: Full server control (stop, whitelist)

### Tailscale Private Access

For private server access (no public IP exposure):

```bash
# 1. Sign up at https://tailscale.com
# 2. Get auth key from https://login.tailscale.com/admin/settings/keys
# 3. Add to .env:
export TF_VAR_tailscale_auth_key="tskey-auth-XXXXXXXXXXXXX"

# 4. Restrict game access to Tailscale network only:
export MINECRAFT_GAME_IPS="100.64.0.0/10"
```

### Adjust Resources

```bash
# Use less than maximum (for testing)
export MINECRAFT_OCPU=2
export MINECRAFT_MEMORY_GB=12
export MINECRAFT_STORAGE_GB=50

# Adjust Java memory accordingly
export MINECRAFT_MIN_MEMORY="2G"
export MINECRAFT_MAX_MEMORY="10G"
```

## Updating the Server

### Update Configuration

1. Edit `.env` with new values
2. Apply changes:
   ```bash
   source .env
   terragrunt apply
   ```

### Update ATM10 Version

1. Check for new version: https://www.curseforge.com/minecraft/modpacks/all-the-mods-10
2. Update `.env`:
   ```bash
   export MINECRAFT_MODPACK_VERSION="5.5"  # New version
   export MINECRAFT_SERVER_JAR_URL="https://..."  # New download URL
   ```
3. Apply and recreate instance:
   ```bash
   source .env
   terragrunt apply
   ```

### Manual Server Update

```bash
# SSH into server
ssh ubuntu@$SERVER_IP

# Stop server
sudo systemctl stop minecraft

# Backup current world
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

## Troubleshooting

### Server Won't Start

```bash
# Check logs
sudo journalctl -u minecraft -n 100

# Common issues:
# 1. Out of memory - reduce MINECRAFT_MAX_MEMORY
# 2. Port in use - check if another instance is running
# 3. Corrupt world - restore from backup
```

### Can't Connect to Server

```bash
# Check if server is running
sudo systemctl status minecraft

# Check if port is open
sudo netstat -tulpn | grep 25565

# Check firewall
sudo ufw status

# Test connectivity from your machine
telnet <SERVER_IP> 25565
```

### Terragrunt Errors

```bash
# Clear cache and reinitialize
terragrunt init -reconfigure

# If state is locked
terragrunt force-unlock <LOCK_ID>

# Validate configuration
terragrunt validate
```

### Network Dependency Issues

```bash
# If network outputs are missing
cd ../network
terragrunt apply
cd ../minecraft_server
terragrunt apply
```

### SSH Connection Issues

```bash
# Verify SSH key is loaded
ssh-add ~/.ssh/id_rsa

# Try with verbose output
ssh -v ubuntu@$SERVER_IP

# Check security group allows your IP
# Update HOME_IP in .env if your IP changed
```

## Cost Analysis

### Oracle Cloud Free Tier

| Resource | Limit | Usage | Cost |
|----------|-------|-------|------|
| Compute | 4 OCPU, 24GB RAM | 4 OCPU, 24GB | **$0** |
| Storage | 200GB total | 100GB | **$0** |
| Object Storage | 20GB | ~5GB | **$0** |
| Bandwidth | 10TB/month | <1TB | **$0** |
| **Total** | | | **$0/month** |

All resources stay within Always Free tier limits.

## Performance Tips

### For Better Performance

```bash
# Lower view distance
export MINECRAFT_VIEW_DISTANCE="8"
export MINECRAFT_SIMULATION_DISTANCE="6"

# Adjust memory for player count
# 1-3 players:  16GB max
# 4-6 players:  18GB max
# 7-10 players: 20GB max
```

### Monitor Performance

```bash
# SSH into server
ssh ubuntu@$SERVER_IP

# Check resource usage
htop

# Check Java memory
sudo -u minecraft jcmd $(pgrep -f minecraft) VM.native_memory summary

# In-game TPS check
/forge tps
```

## Cleanup

### Destroy Server (Keep Network)

```bash
# In minecraft_server directory
terragrunt destroy
```

### Destroy Everything

```bash
# Destroy minecraft server
cd terragrunt/oci/minecraft_server
terragrunt destroy

# Destroy network
cd ../network
terragrunt destroy
```

## Security Best Practices

1. **Restrict SSH Access**:
   ```bash
   export HOME_IP="YOUR.IP.ADDRESS/32"
   export MINECRAFT_ADMIN_IPS="${HOME_IP}"
   ```

2. **Use Whitelist**:
   ```bash
   export MINECRAFT_WHITELIST="true"
   ```

3. **Use Tailscale** for private access instead of public IP

4. **Regular Backups**: Keep enabled and test restore process

5. **Monitor Logs**: Check for suspicious activity
   ```bash
   sudo journalctl -u minecraft -f | grep -i "banned\|kicked\|hack"
   ```

## Additional Resources

- **Module Documentation**: `../../../modules/oci/minecraft_server/README.md`
- **ATM10 Wiki**: https://www.curseforge.com/minecraft/modpacks/all-the-mods-10
- **Oracle Cloud Docs**: https://docs.oracle.com/en-us/iaas/
- **Terragrunt Docs**: https://terragrunt.gruntwork.io/
- **OpenTofu Docs**: https://opentofu.org/

## Support

- **Issues**: Open an issue in the repository
- **ATM10 Discord**: Join the ATM Team Discord for modpack support
- **OCI Support**: Use Oracle Cloud support for infrastructure issues

---

**Happy Mining!** ⛏️ Connect to your server at `<public_ip>:25565`
