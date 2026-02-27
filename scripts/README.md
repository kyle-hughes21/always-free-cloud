# Helper Scripts

This directory contains helper scripts that automate common tasks for the always-free cloud infrastructure.

## Quick Reference

| Script | Purpose | Usage |
|--------|---------|-------|
| [deploy.sh](#deploysh) | Full infrastructure deployment | `./scripts/deploy.sh` |
| [fetch-secrets.sh](#fetch-secretssh) | Fetch secrets from Bitwarden | `./scripts/fetch-secrets.sh` |
| [retry-compute.sh](#retry-computesh) | Retry OCI compute deployment | `./scripts/retry-compute.sh` |
| [validate-tofu-setup.sh](#validate-tofu-setupsh) | Validate Terraform setup | `./scripts/validate-tofu-setup.sh` |
| [security-scan.sh](#security-scansh) | Run security scans | `./scripts/security-scan.sh` |
| [setup-bitwarden-secrets.sh](#setup-bitwarden-secretssh) | Setup Bitwarden secrets | `./scripts/setup-bitwarden-secrets.sh` |
| [setup-cloudflare-tunnels.sh](#setup-cloudflare-tunnelssh) | Setup Cloudflare tunnels | `./scripts/setup-cloudflare-tunnels.sh` |
| [setup-grafana-cloud-secrets.sh](#setup-grafana-cloud-secretssh) | Setup Grafana Cloud | `./scripts/setup-grafana-cloud-secrets.sh` |
| [setup-pre-commit-hooks.sh](#setup-pre-commit-hookssh) | Install pre-commit hooks | `./scripts/setup-pre-commit-hooks.sh` |

## Recommended: Use Justfile

Instead of running scripts directly, use the `justfile` in the project root:

```bash
just deploy         # instead of ./scripts/deploy.sh
just fetch-secrets  # instead of ./scripts/fetch-secrets.sh
just retry-compute  # instead of ./scripts/retry-compute.sh
just validate       # instead of ./scripts/validate-tofu-setup.sh
```

Run `just` or `just --list` to see all available commands.

---

## Script Details

### deploy.sh

**Purpose**: Full infrastructure deployment with interactive options.

**What it does**:
- Checks dependencies (tofu, terragrunt)
- Validates environment variables
- Deploys OCI infrastructure
- Optionally deploys GCP resources
- Sets up Cloudflare tunnels (if configured)
- Shows deployment summary

**Usage**:
```bash
# Deploy everything
./scripts/deploy.sh

# Show planned changes
./scripts/deploy.sh plan

# Destroy infrastructure
./scripts/deploy.sh destroy

# Show help
./scripts/deploy.sh help
```

**Or use justfile**:
```bash
just deploy   # Deploy
just plan     # Plan
just destroy  # Destroy
```

**Environment Variables Required**:
- `OCI_TENANCY_OCID` - OCI tenancy ID
- `OCI_USER_OCID` - OCI user ID
- `OCI_FINGERPRINT` - API key fingerprint
- `OCI_PRIVATE_KEY_PATH` - Path to private key

---

### fetch-secrets.sh

**Purpose**: Fetch secrets from Bitwarden and export to environment.

**What it does**:
- Logs into Bitwarden CLI
- Retrieves OCI credentials
- Exports as environment variables
- Sources in current shell

**Usage**:
```bash
# Run and source in current shell
source ./scripts/fetch-secrets.sh

# Or use justfile
just fetch-secrets
```

**Prerequisites**:
- Bitwarden CLI installed (`brew install bitwarden-cli`)
- Bitwarden account with OCI secrets
- Secrets named: `OCI Credentials`

**What it exports**:
- `OCI_TENANCY_OCID`
- `OCI_USER_OCID`
- `OCI_FINGERPRINT`
- `OCI_PRIVATE_KEY_PATH`
- `OCI_REGION`
- `OCI_COMPARTMENT_ID`

---

### retry-compute.sh

**Purpose**: Automatically retry OCI compute deployment until successful.

**What it does**:
- Attempts to deploy compute_base module
- Retries every 5 minutes on failure
- Continues until successful
- Handles "Out of capacity" errors

**Usage**:
```bash
# Run in foreground
./scripts/retry-compute.sh

# Run in background (recommended)
nohup ./scripts/retry-compute.sh > retry.log 2>&1 &

# Or use justfile
just retry-compute
```

**Best Times to Run**:
- Early morning (3-6 AM ET)
- Late night (11 PM - 2 AM ET)
- Weekends

**Notes**:
- Runs indefinitely until successful
- Press Ctrl+C to stop
- Check logs for progress
- See [RETRY-GUIDE.md](../docs/RETRY-GUIDE.md) for details

---

### validate-tofu-setup.sh

**Purpose**: Validate Terraform/Terragrunt configuration.

**What it does**:
- Checks OpenTofu installation
- Verifies Terragrunt setup
- Validates OCI credentials
- Tests authentication
- Checks required variables

**Usage**:
```bash
./scripts/validate-tofu-setup.sh

# Or use justfile
just validate
```

**Checks performed**:
- ✅ OpenTofu version
- ✅ Terragrunt version
- ✅ OCI credentials present
- ✅ OCI authentication works
- ✅ Region is us-ashburn-1
- ✅ Compartment ID valid

---

### security-scan.sh

**Purpose**: Run security scans on infrastructure code.

**What it does**:
- Scans for hardcoded secrets
- Checks for security misconfigurations
- Validates IAM policies
- Runs tfsec (if installed)
- Runs gitleaks

**Usage**:
```bash
./scripts/security-scan.sh

# Or use justfile
just security-scan
```

**Prerequisites**:
- `gitleaks` installed (optional)
- `tfsec` installed (optional)

**What it scans**:
- Terraform files for secrets
- Git history for leaked credentials
- Security best practices
- OCI resource configurations

---

### setup-bitwarden-secrets.sh

**Purpose**: Interactive setup of secrets in Bitwarden.

**What it does**:
- Guides through Bitwarden login
- Creates required secret entries
- Configures OCI credentials
- Sets up optional integrations
- Validates secret structure

**Usage**:
```bash
./scripts/setup-bitwarden-secrets.sh

# Or use justfile
just setup-secrets
```

**Interactive Steps**:
1. Login to Bitwarden
2. Enter OCI credentials
3. Configure optional services
4. Verify all secrets

**Creates**:
- OCI Credentials entry
- Optional: Cloudflare credentials
- Optional: Grafana Cloud credentials
- Optional: Tailscale credentials

---

### setup-cloudflare-tunnels.sh

**Purpose**: Setup Cloudflare Tunnels for zero-exposure access.

**What it does**:
- Creates Cloudflare Tunnel
- Configures DNS records
- Sets up tunnel credentials
- Deploys tunnel configurations

**Usage**:
```bash
./scripts/setup-cloudflare-tunnels.sh

# Or use justfile
just setup-cloudflare
```

**Prerequisites**:
- Cloudflare account
- Domain managed by Cloudflare
- Cloudflare API token

**Environment Variables**:
- `CLOUDFLARE_ZONE_ID`
- `CLOUDFLARE_ACCOUNT_ID`
- `CLOUDFLARE_API_TOKEN`

---

### setup-grafana-cloud-secrets.sh

**Purpose**: Configure Grafana Cloud monitoring integration.

**What it does**:
- Sets up Grafana Cloud credentials
- Creates API keys
- Configures Grafana Agent
- Stores secrets in Bitwarden

**Usage**:
```bash
./scripts/setup-grafana-cloud-secrets.sh

# Or use justfile
just setup-grafana
```

**Prerequisites**:
- Grafana Cloud account (free tier)
- Access to Grafana Cloud portal

**Creates**:
- Grafana Cloud API key
- Prometheus push credentials
- Loki push credentials

---

### setup-pre-commit-hooks.sh

**Purpose**: Install and configure pre-commit hooks.

**What it does**:
- Installs pre-commit framework
- Configures security hooks
- Sets up Terraform formatting
- Enables secret scanning

**Usage**:
```bash
./scripts/setup-pre-commit-hooks.sh

# Or use justfile (during initial setup)
just setup
```

**Hooks Installed**:
- Terraform format check
- GitLeaks secret scanning
- Trailing whitespace removal
- YAML syntax validation
- Large file prevention

**Manual Run**:
```bash
pre-commit run --all-files
```

---

## Script Best Practices

### Running Scripts

1. **Always use justfile when available**:
   ```bash
   just deploy    # Better than ./scripts/deploy.sh
   ```

2. **Source environment scripts**:
   ```bash
   source ./scripts/fetch-secrets.sh
   ```

3. **Check exit codes**:
   ```bash
   if ./scripts/validate-tofu-setup.sh; then
       echo "Valid!"
   fi
   ```

### Environment Variables

Most scripts use environment variables. Load them with:

```bash
# From Bitwarden
source ./scripts/fetch-secrets.sh

# Or from .env file (if you have one)
source .env
```

### Error Handling

All scripts return appropriate exit codes:
- `0` - Success
- `1` - General error
- `2` - Missing dependencies
- `3` - Authentication failure

### Logging

Scripts log to stdout/stderr. Capture with:

```bash
# Save logs
./scripts/deploy.sh 2>&1 | tee deploy.log

# Background with logs
nohup ./scripts/retry-compute.sh > retry.log 2>&1 &
```

## Troubleshooting

### Script Won't Run

```bash
# Make executable
chmod +x ./scripts/<script-name>.sh

# Check for bash
which bash
```

### Dependencies Missing

```bash
# Install via justfile
just setup

# Or manually
brew install bitwarden-cli jq
```

### Authentication Failures

```bash
# Validate setup
just validate

# Re-fetch secrets
just fetch-secrets
```

### Permission Errors

```bash
# Fix script permissions
chmod +x ./scripts/*.sh

# Fix directory permissions
chmod 755 ./scripts
```

## Contributing

When adding new scripts:

1. Follow existing naming conventions
2. Add error handling and validation
3. Include usage documentation
4. Update this README
5. Add to justfile if appropriate
6. Make executable: `chmod +x script.sh`

## Support

- **Documentation**: See [docs/](../docs/)
- **Issues**: Use GitHub Issues
- **Discussions**: GitHub Discussions

---

**Location**: `scripts/`  
**Last Updated**: 2024  
**All scripts**: BSD/MIT License