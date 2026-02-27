# Minecraft Server Quick Start Guide

Get your ATM10 Minecraft server running on Oracle Cloud in 30 minutes!

## Prerequisites Checklist

- [ ] Oracle Cloud account created
- [ ] OCI API keys generated
- [ ] SSH keys available
- [ ] OpenTofu 1.6.2+ installed
- [ ] Terragrunt 0.86.2+ installed

## Step 1: Get OCI Credentials (15 min)

Need help? See [OCI-SETUP.md](./OCI-SETUP.md) for detailed instructions.

### Required Values

```bash
# Get these from OCI Console
Tenancy OCID:    Profile → Tenancy → OCID
User OCID:       Profile → User Settings → OCID
Compartment:     Identity → Compartments → Create/Select
Region:          us-ashburn-1 (or your home region)
Namespace:       Tenancy Details → Object Storage Namespace

# Generate API keys
cd ~/.oci
openssl genrsa -out oci_api_key.pem 2048
openssl rsa -pubout -in oci_api_key.pem -out oci_api_key_public.pem

# Add public key to: Profile → User Settings → API Keys
# Save the fingerprint shown

# Get your public IP
curl ifconfig.me
# Result: 1.2.3.4 → use as: 1.2.3.4/32
```

## Step 2: Configure Environment (2 min)

```bash
cd terragrunt/oci/minecraft_server
cp .env.example .env
nano .env
```

**Fill in these minimum required values:**

```bash
export TF_VAR_tenancy_ocid="ocid1.tenancy.oc1..aaaaaaaXXXXX"
export TF_VAR_user_ocid="ocid1.user.oc1..aaaaaaaXXXXX"
export TF_VAR_fingerprint="aa:bb:cc:dd:ee:ff:00:11:22:33:44:55:66:77:88:99"
export TF_VAR_private_key_path="~/.oci/oci_api_key.pem"
export TF_VAR_compartment_id="ocid1.compartment.oc1..aaaaaaaXXXXX"
export TF_VAR_region="us-ashburn-1"
export OCI_NAMESPACE="your-namespace"
export TF_VAR_ssh_public_key="ssh-rsa AAAAB3NzaC1yc2E..."
export HOME_IP="1.2.3.4/32"
```

## Step 3: Deploy Network (3 min)

```bash
cd ../network
source ../minecraft_server/.env
terragrunt init
terragrunt apply -auto-approve
```

## Step 4: Deploy Minecraft Server (3 min)

```bash
cd ../minecraft_server
source .env
terragrunt init
terragrunt apply -auto-approve
```

**Wait time**: 10-15 minutes for server installation

## Step 5: Monitor Installation (10-15 min)

```bash
# Get server IP
SERVER_IP=$(terragrunt output -raw public_ip)
echo "Server IP: $SERVER_IP"

# SSH and watch logs
ssh ubuntu@$SERVER_IP
sudo journalctl -u minecraft -f

# Wait for this message:
# [Server thread/INFO]: Done! For help, type "help"
```

## Step 6: Connect & Play! (1 min)

```bash
# Get connection address
cd terragrunt/oci/minecraft_server
terragrunt output server_address

# In Minecraft:
# Multiplayer → Direct Connect
# Address: <ip>:25565
```

## Optional: Add Yourself as Operator

```bash
# SSH into server
ssh ubuntu@$SERVER_IP

# Add op (replace YourMinecraftName)
sudo systemctl stop minecraft
sudo nano /opt/minecraft/server/ops.json
```

Add this (get UUID from https://mcuuid.net/):
```json
[
  {
    "uuid": "your-uuid-here",
    "name": "YourMinecraftName",
    "level": 4,
    "bypassesPlayerLimit": false
  }
]
```

```bash
sudo systemctl start minecraft
```

## Quick Reference Commands

```bash
# Server Management
sudo systemctl status minecraft    # Check status
sudo systemctl restart minecraft   # Restart
sudo systemctl stop minecraft      # Stop
sudo journalctl -u minecraft -f    # View logs

# Backups
sudo /opt/minecraft/scripts/backup.sh                      # Create backup
sudo /opt/minecraft/scripts/restore_backup.sh <name>       # Restore

# Get Info
terragrunt output                  # All outputs
terragrunt output server_address   # Connection address
terragrunt output ssh_connection   # SSH command
```

## Troubleshooting Quick Fixes

### Can't Connect to Server

```bash
# Check server is running
ssh ubuntu@$SERVER_IP 'sudo systemctl status minecraft'

# Check port is open
telnet $SERVER_IP 25565

# Update firewall if needed
ssh ubuntu@$SERVER_IP 'sudo ufw allow 25565/tcp'
```

### Server Won't Start

```bash
# Check logs
ssh ubuntu@$SERVER_IP 'sudo journalctl -u minecraft -n 100'

# Common fix: Reduce memory
cd terragrunt/oci/minecraft_server
nano .env
# Change: export MINECRAFT_MAX_MEMORY="16G"
source .env
terragrunt apply
```

### OCI Authentication Fails

```bash
# Test credentials
oci os ns get

# If fails, verify:
cat ~/.oci/oci_api_key.pem  # Private key exists
echo $TF_VAR_fingerprint     # Fingerprint is set
echo $TF_VAR_tenancy_ocid    # Tenancy is set
```

## Cleanup (When Done)

```bash
# Destroy Minecraft server
cd terragrunt/oci/minecraft_server
terragrunt destroy -auto-approve

# Destroy network (optional)
cd ../network
terragrunt destroy -auto-approve
```

## Cost Tracking

This setup uses **$0/month** within Always Free tier:
- ✅ 4 OCPU, 24GB RAM (Free: 4 OCPU, 24GB)
- ✅ 100GB Storage (Free: 200GB total)
- ✅ Object Storage (Free: 20GB)
- ✅ 1 Public IP (Free: 2 IPs)

**Total: $0.00/month** 🎉

## What You Get

- **ATM10 v5.4** - Latest All the Mods 10 pack
- **500+ Mods** - Fully installed and configured
- **20GB RAM** - Allocated to Minecraft (4GB for OS)
- **Daily Backups** - Automatic to Object Storage
- **Systemd Service** - Easy management
- **Optimized JVM** - Aikar's flags pre-configured

## Server Specs

| Component | Specification |
|-----------|---------------|
| CPU | 4 OCPU ARM Ampere A1 |
| RAM | 24GB (20GB to Minecraft) |
| Storage | 100GB SSD |
| Network | 10TB/month bandwidth |
| OS | Ubuntu 22.04 LTS |
| Java | OpenJDK 21 |
| Minecraft | 1.21.1 |
| NeoForge | 21.1.85 |

## Performance Expectations

- **Players**: 5-10 recommended, up to 20 supported
- **TPS**: 18-20 (target: 20)
- **View Distance**: 10 chunks (configurable)
- **RAM Usage**: ~20-22GB with players
- **CPU Usage**: 50-80% during active play

## Next Steps

- [ ] Add friends to whitelist
- [ ] Configure server.properties
- [ ] Set up automatic backups schedule
- [ ] Join ATM Discord for mod support
- [ ] Check out mods in /opt/minecraft/server/mods/

## Need More Help?

- **Detailed Setup**: [OCI-SETUP.md](./OCI-SETUP.md)
- **Deployment Guide**: [README.md](./README.md)
- **Module Docs**: [../../../modules/oci/minecraft_server/README.md](../../../modules/oci/minecraft_server/README.md)
- **Testing Info**: [TESTING.md](./TESTING.md)
- **ATM10 Wiki**: https://www.curseforge.com/minecraft/modpacks/all-the-mods-10

---

**Time to Play**: ~30 minutes from start to finish! 🎮⚡