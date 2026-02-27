# Minecraft Server Module - Testing & Validation

## Testing Status

✅ **Module Syntax**: PASSED  
✅ **Terraform Validation**: PASSED  
✅ **Terragrunt HCL Format**: PASSED  
⏳ **Full Deployment**: NOT YET TESTED (requires OCI credentials)

## What Has Been Validated

### 1. Module Structure ✅
- All Terraform files are properly formatted
- Module structure follows always-free-cloud conventions
- Provider requirements are correct (OCI, Random, Template)

### 2. Terraform Configuration ✅
```bash
cd modules/oci/minecraft_server
tofu init    # SUCCESS - All providers installed
tofu validate # SUCCESS - Configuration is valid
tofu fmt     # SUCCESS - All files formatted
```

### 3. Terragrunt Configuration ✅
- `terragrunt.hcl` syntax is correct
- Dependencies properly declared
- Environment variable interpolation configured
- All inputs properly mapped

### 4. Template Files ✅
- `cloud-init.yaml` - 420+ lines of automated setup
- Scripts embedded correctly (backup, restore, mod_refresh)
- Variables properly interpolated

## Validation Results

### Module Files Created
```
modules/oci/minecraft_server/
├── main.tf              ✅ 278 lines - Infrastructure resources
├── vars.tf              ✅ 192 lines - Input variables
├── outputs.tf           ✅  90 lines - Output values
├── versions.tf          ✅  20 lines - Provider requirements
├── CHANGELOG.md         ✅ 111 lines - Version history
├── README.md            ✅ 515 lines - Complete documentation
├── templates/
│   └── cloud-init.yaml  ✅ 423 lines - Server bootstrap
└── scripts/             ✅ (embedded in cloud-init)
```

### Terragrunt Files Created
```
terragrunt/oci/minecraft_server/
├── terragrunt.hcl       ✅ 105 lines - Deployment config
├── .env.example         ✅ 152 lines - Environment template
├── README.md            ✅ 541 lines - Deployment guide
└── TESTING.md           ✅ This file
```

## Known Issues

### 1. Dependency on Network Module
**Status**: EXPECTED BEHAVIOR  
**Description**: Terragrunt init fails because network module hasn't been deployed yet.

```
Error: Failed to execute "tofu output -json" in ../network/
```

**Resolution**: This is normal. The network module must be deployed first:
```bash
cd terragrunt/oci/network
terragrunt init
terragrunt apply
```

### 2. OCI Credentials Required
**Status**: EXPECTED - NOT AN ERROR  
**Description**: Cannot proceed with deployment without valid OCI credentials.

**Resolution**: Set up OCI credentials in `.env` file (see `.env.example`)

### 3. Template Provider Deprecation
**Status**: WARNING (non-blocking)  
**Description**: Hashicorp template provider is deprecated.

```
Warning: This provider is deprecated. Please use the built-in 
template functions instead.
```

**Impact**: None - provider still works fine. Could be migrated to templatefile() function later.

## Next Steps to Deploy

### Step 1: Set Up OCI Credentials

1. Create OCI account: https://cloud.oracle.com
2. Generate API keys:
   ```bash
   mkdir -p ~/.oci
   cd ~/.oci
   openssl genrsa -out oci_api_key.pem 2048
   openssl rsa -pubout -in oci_api_key.pem -out oci_api_key_public.pem
   ```
3. Add public key to OCI Console (User Settings → API Keys)
4. Get required OCIDs from console

### Step 2: Configure Environment

```bash
cd terragrunt/oci/minecraft_server
cp .env.example .env
# Edit .env with your OCI credentials and settings
nano .env
```

**Minimum Required Variables:**
- `TF_VAR_tenancy_ocid`
- `TF_VAR_user_ocid`
- `TF_VAR_fingerprint`
- `TF_VAR_private_key_path`
- `TF_VAR_compartment_id`
- `TF_VAR_region`
- `OCI_NAMESPACE`
- `TF_VAR_ssh_public_key`
- `HOME_IP`

### Step 3: Deploy Network (First Time Only)

```bash
cd terragrunt/oci/network
source ../minecraft_server/.env  # Use same credentials
terragrunt init
terragrunt plan
terragrunt apply
```

### Step 4: Deploy Minecraft Server

```bash
cd ../minecraft_server
source .env
terragrunt init
terragrunt plan
terragrunt apply
```

### Step 5: Monitor Deployment

```bash
# Get server IP
SERVER_IP=$(terragrunt output -raw public_ip)

# SSH into server
ssh ubuntu@$SERVER_IP

# Watch server setup
sudo journalctl -u minecraft -f

# Wait for "Done!" message (10-15 minutes)
```

### Step 6: Connect & Play

```bash
# Get connection info
terragrunt output

# In Minecraft client:
# Multiplayer → Add Server
# Address: <public_ip>:25565
```

## Testing Checklist

Use this checklist when performing a full deployment test:

### Pre-Deployment
- [ ] OCI credentials configured in `.env`
- [ ] SSH key exists and path is correct
- [ ] Home IP address is current
- [ ] OCI compartment created
- [ ] Network module deployed successfully

### Deployment
- [ ] `terragrunt init` completes without errors
- [ ] `terragrunt plan` shows expected resources
- [ ] `terragrunt apply` completes successfully
- [ ] Instance is created in OCI console
- [ ] Public IP is assigned
- [ ] Object storage bucket is created

### Post-Deployment
- [ ] Can SSH into server
- [ ] Minecraft service is running (`systemctl status minecraft`)
- [ ] Server logs show successful startup
- [ ] Can connect from Minecraft client
- [ ] Can join and play on server
- [ ] Automatic backup is scheduled (crontab -l)
- [ ] Backup script works manually
- [ ] Server survives restart

### Cleanup
- [ ] `terragrunt destroy` removes all resources
- [ ] No orphaned resources in OCI console
- [ ] Object storage bucket is deleted (if enabled)

## Performance Validation

Once deployed, validate performance:

```bash
# SSH into server
ssh ubuntu@$SERVER_IP

# Check resource usage
htop

# Check Java memory
sudo -u minecraft jcmd $(pgrep -f minecraft) VM.native_memory summary

# In Minecraft, check TPS
/forge tps
```

**Expected Results:**
- CPU: 50-80% utilization with players
- RAM: 20-22GB used (out of 24GB)
- TPS: 18-20 (target is 20)
- View distance working at configured level

## Troubleshooting Validation

### If Deployment Fails

1. **Check logs:**
   ```bash
   terragrunt init --terragrunt-log-level debug
   ```

2. **Verify network module:**
   ```bash
   cd ../network
   terragrunt output
   ```

3. **Check OCI credentials:**
   ```bash
   # Test with OCI CLI
   oci os ns get
   ```

### If Server Won't Start

1. **Check bootstrap logs:**
   ```bash
   ssh ubuntu@$SERVER_IP
   sudo journalctl -u cloud-init -f
   sudo journalctl -u minecraft -f
   ```

2. **Common issues:**
   - Out of memory → Reduce max_memory
   - Download failed → Check server_jar_url
   - Port in use → Check for duplicate instances

### If Can't Connect

1. **Test network:**
   ```bash
   telnet $SERVER_IP 25565
   ```

2. **Check firewall:**
   ```bash
   ssh ubuntu@$SERVER_IP
   sudo ufw status
   sudo netstat -tulpn | grep 25565
   ```

3. **Verify security group:**
   - Check OCI Console → Networking → NSG
   - Ensure port 25565 is open for your IP

## Module Improvements Needed

### High Priority
- [ ] Add example without dependency on network module
- [ ] Add mock mode for testing without OCI credentials
- [ ] Create automated test script

### Medium Priority
- [ ] Migrate from template provider to templatefile()
- [ ] Add data validation for server_jar_url
- [ ] Add health check probe
- [ ] Add Prometheus metrics exporter

### Low Priority
- [ ] Add Discord webhook integration
- [ ] Implement auto-shutdown feature
- [ ] Add RCON support
- [ ] Add DynMap integration

## Validation Commands Reference

```bash
# Module validation (no credentials needed)
cd modules/oci/minecraft_server
tofu init
tofu validate
tofu fmt -check

# Terragrunt syntax check
cd terragrunt/oci/minecraft_server
terragrunt hcl format
terragrunt render-json > /dev/null  # Validates HCL

# Full deployment test (requires credentials)
source .env
terragrunt init
terragrunt plan
terragrunt apply -auto-approve

# Get outputs
terragrunt output
terragrunt output -raw public_ip
terragrunt output -json

# Cleanup
terragrunt destroy -auto-approve
```

## Success Criteria

The module is considered fully validated when:

1. ✅ Terraform configuration is syntactically valid
2. ✅ Terragrunt HCL is properly formatted
3. ⏳ Network dependency can be resolved
4. ⏳ Deployment completes without errors
5. ⏳ Server boots and starts Minecraft
6. ⏳ Players can connect and play
7. ⏳ Backups work correctly
8. ⏳ Server survives restart
9. ⏳ Cleanup removes all resources
10. ⏳ Cost stays within free tier

**Current Status: 2/10 Complete** (module structure validated)

## Notes

- All syntax validation passed ✅
- Module is ready for deployment testing
- Requires valid OCI credentials to proceed
- Network module must be deployed first
- Full deployment test expected to take 15-20 minutes
- First boot will download ~2GB of ATM10 server files

---

**Last Updated**: 2024-12-21  
**Validated By**: Automated syntax checks + manual review  
**Next Step**: Deploy network module, then test full deployment