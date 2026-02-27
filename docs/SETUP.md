# Complete Setup Guide

## Prerequisites

**Required Accounts (All Free)**:
- [Oracle Cloud](https://cloud.oracle.com) - Main infrastructure
- [Bitwarden](https://bitwarden.com) - Secure credential storage  
- [Tailscale](https://tailscale.com) - Secure networking
- [Cloudflare](https://cloudflare.com) - Professional domain access
- [Google Cloud](https://cloud.google.com) - Optional monitoring

**Install Tools**:
```bash
# macOS
brew install tofuenv tgenv bitwarden-cli jq
tofuenv install && tgenv install

# Linux (Ubuntu/Debian)
sudo apt update && sudo apt install -y git curl jq
sudo snap install bw
# Follow manual installation for tofuenv/tgenv (see GitHub repos)
```

## Setup Process

### 1. Account Configuration

**Oracle Cloud**:
1. Sign up at cloud.oracle.com
2. Go to Identity & Security → Users → Your User → API Keys
3. Generate API Key Pair and save configuration

**Bitwarden**:
1. Create account at bitwarden.com
2. Generate API credentials in Web Vault → Settings → Security

**Tailscale**:
1. Create account and install on all devices
2. Generate auth key in admin console

**Cloudflare**:
1. Add your domain to Cloudflare
2. Get Zone ID and Global API Key from dashboard

### 2. Secure Credential Setup

```bash
# Interactive setup (recommended)
./setup-bitwarden-secrets.sh
```

This script securely stores all credentials in Bitwarden:
- Oracle Cloud API configuration
- Bitwarden API credentials  
- Tailscale auth keys
- Cloudflare API tokens
- SSH keys and IP addresses
- Auto-generated secure passwords

### 3. Deploy Infrastructure

```bash
# Load credentials and deploy
source ./fetch-secrets.sh
./deploy.sh
```

## Monitoring & Observability

Your infrastructure includes unified monitoring across clouds:

**Components**:
- **Grafana**: Unified dashboards at `https://grafana.yourdomain.com`
- **Prometheus**: Metrics collection and alerting
- **Uptime Kuma**: Service health monitoring

**Architecture**:
```
Oracle Cloud (Apps) ──┐
                      ├─► GCP Monitoring Hub ──► Single Dashboard
Google Cloud (Mon) ───┘     │
                            ├─ Cross-cloud metrics
Tailscale Mesh ─────────────┘ └─ Professional access
```

**Access**:
- Professional: `https://grafana.yourdomain.com` 
- Tailscale: `https://gcp-monitoring.tailnet.ts.net`

## Security

**Built-in Security**:
- Zero public IPs - all access via encrypted tunnels
- Bitwarden secret management - no hardcoded credentials
- Tailscale zero-trust networking
- Cloudflare edge security
- Automated security scanning via GitHub Actions

**Manual Security Scan**:
```bash
./scripts/security-scan.sh          # Quick scan
./scripts/security-scan.sh secrets  # Secrets + patterns  
./scripts/security-scan.sh iac      # Infrastructure security
```

## Management Commands

```bash
# Check status
terragrunt run-all plan --terragrunt-working-dir terragrunt/

# Apply changes  
terragrunt run-all apply --terragrunt-working-dir terragrunt/

# Destroy everything
terragrunt run-all destroy --terragrunt-working-dir terragrunt/

# Re-deploy applications
cd modules/oci/k3s/helm-charts && ./deploy.sh
```

## Troubleshooting

**Common Issues**:
- Authentication errors → Check Bitwarden credentials with `bw status`
- Network timeouts → Verify Tailscale connectivity with `tailscale ping`
- Deployment failures → Check Oracle Cloud limits and quotas
- SSL errors → Verify Cloudflare DNS settings

**Debug Commands**:
```bash
# Check OpenTofu/Terragrunt
tofu version && terragrunt --version

# Validate secrets
./validate-tofu-setup.sh

# Check connectivity
tailscale status
``` 