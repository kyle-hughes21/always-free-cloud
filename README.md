# Always-Free Multi-Cloud Infrastructure

🚀 **Production-ready cloud infrastructure using only free-tier resources**

Deploy powerful infrastructure on Oracle Cloud's always-free tier with modular Terraform/Terragrunt configurations. Everything automated with a simple `justfile`.

## What You Get

- **Compute**: 4 ARM CPUs, 24GB RAM, 200GB storage (Oracle Cloud)
- **Kubernetes**: Full K3s cluster with Helm chart support
- **Gaming**: Minecraft server with ATM10 modpack
- **Zero Cost**: $0/month forever (equivalent value: ~$75-100/month)
- **One Command**: Deploy entire stack with `just deploy`

## Quick Start

### Prerequisites

```bash
# macOS
brew install tofuenv tgenv bitwarden-cli jq just

# Linux
# Install OpenTofu, Terragrunt, Bitwarden CLI, jq, and just via your package manager

# Install specific versions
tofuenv install
tgenv install
```

**Required Accounts** (all free):
- [Oracle Cloud](https://www.oracle.com/cloud/free/) - Infrastructure
- [Bitwarden](https://bitwarden.com/) - Secrets management

### Initial Setup

```bash
# 1. Clone and setup
git clone <this-repo>
cd always-free-cloud
just setup

# 2. Configure secrets (interactive)
just setup-secrets

# 3. Deploy infrastructure
just deploy-oci

# 4. Choose your workload
just deploy-k3s         # Kubernetes cluster
# OR
just deploy-minecraft   # Minecraft server

# 5. (Optional) Deploy applications
just deploy-charts      # Requires k3s
```

That's it! 🎉

## Common Commands

```bash
# View all available commands
just

# Deploy specific components
just deploy-oci         # OCI compute base
just deploy-k3s         # Kubernetes cluster
just deploy-minecraft   # Minecraft server
just deploy-charts      # Helm applications

# Utilities
just status             # Show deployment status
just ssh                # SSH into instance
just validate           # Check configuration
just outputs            # Show infrastructure outputs
just clean              # Clean cache
just retry-compute      # Retry OCI deployment (capacity issues)

# Destroy
just destroy            # Destroy all (with confirmation)
just destroy-module k3s # Destroy specific module
```

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│ Oracle Cloud Infrastructure (Always Free Tier)              │
│                                                              │
│  Compute Base (Foundation)                                  │
│  ├─ 4 OCPU ARM instances (Ampere A1)                        │
│  ├─ 24 GB RAM total                                         │
│  ├─ 200 GB block storage                                    │
│  ├─ Virtual Cloud Network (10.0.0.0/16)                     │
│  └─ Security groups & firewall rules                        │
│                                                              │
│  Workload Modules (Choose One)                              │
│  ├─ K3s Kubernetes Cluster                                  │
│  │  └─ Charts Module (Applications)                         │
│  │     ├─ Infrastructure (Ingress, Cert Manager)            │
│  │     ├─ Monitoring (Grafana Stack)                        │
│  │     └─ Applications (Self-hosted services)              │
│  │                                                           │
│  └─ Minecraft Server (ATM10 Modpack)                        │
│     ├─ Automated backups                                    │
│     ├─ Resource optimization                                │
│     └─ Tailscale integration                                │
└─────────────────────────────────────────────────────────────┘
```

## Module Structure

### Foundation
- `modules/oci/compute_base` - Compute instances, networking, security
- `modules/oci/network` - Advanced networking configurations
- `modules/oci/storage` - Block volume management

### Workloads (Mutually Exclusive)
- `modules/oci/k3s` - Kubernetes cluster installation
- `modules/oci/minecraft_server` - Minecraft server with ATM10 modpack

### Applications (Requires K3s)
- `modules/oci/charts` - Helm chart deployments on K3s

## Project Structure

```
always-free-cloud/
├── justfile              # All common tasks
├── README.md             # This file
├── CHANGELOG.md          # Version history
│
├── modules/              # Terraform modules
│   ├── oci/              # Oracle Cloud modules
│   │   ├── compute_base/
│   │   ├── k3s/
│   │   ├── minecraft_server/
│   │   ├── charts/
│   │   ├── network/
│   │   └── storage/
│   ├── cloudflare/
│   └── gcp/
│
├── terragrunt/           # Deployment configurations
│   ├── oci/
│   │   ├── compute_base/
│   │   ├── k3s/
│   │   ├── minecraft_server/
│   │   └── charts/
│   └── gcp/
│
├── scripts/              # Helper scripts
│   ├── deploy.sh
│   ├── retry-compute.sh
│   ├── fetch-secrets.sh
│   ├── setup-bitwarden-secrets.sh
│   ├── setup-cloudflare-tunnels.sh
│   ├── setup-grafana-cloud-secrets.sh
│   ├── validate-tofu-setup.sh
│   ├── security-scan.sh
│   └── setup-pre-commit-hooks.sh
│
├── docs/                 # Documentation
│   ├── README.md         # Documentation index
│   ├── SETUP.md          # Detailed setup guide
│   ├── TROUBLESHOOTING.md
│   ├── REGION-POLICY.md  # OCI region requirements
│   ├── RETRY-GUIDE.md    # Handling capacity issues
│   ├── MONITORING.md
│   ├── APPLICATIONS.md
│   ├── GITHUB-ACTIONS.md
│   └── archive/          # Historical docs
│
└── .github/              # CI/CD workflows
```

## Use Cases

### 🚢 Kubernetes Cluster (K3s)

Perfect for:
- Self-hosted applications (Nextcloud, GitLab, etc.)
- Learning Kubernetes
- Development environments
- Personal services

**Includes**: K3s, Helm charts, Ingress, Cert Manager, Monitoring

```bash
just deploy-oci
just deploy-k3s
just deploy-charts
```

### 🎮 Minecraft Server

Perfect for:
- Playing with friends
- Modded Minecraft (ATM10 - All the Mods 10)
- Learning infrastructure automation

**Includes**: ATM10 modpack, automatic backups, Tailscale access

```bash
just deploy-oci
just deploy-minecraft
```

## Key Features

✅ **Modular Design** - Separation of compute, workload, and applications  
✅ **Always Free** - Stays within Oracle's free tier limits  
✅ **Secure** - Bitwarden secrets, Tailscale networking, no public exposure  
✅ **Automated** - One-command deployment with justfile  
✅ **Production Ready** - Monitoring, backups, SSL certificates  
✅ **Well Documented** - Comprehensive guides and troubleshooting

## Free Tier Limits

| Resource | Limit | Notes |
|----------|-------|-------|
| ARM CPUs | 4 OCPU | Ampere A1 |
| RAM | 24 GB | Total across instances |
| Storage | 200 GB | Block volumes |
| Networking | 10 TB/month | Outbound transfer |
| Load Balancer | 1 instance | 10 Mbps bandwidth |

**Total Monthly Value**: ~$75-100 • **Your Cost**: $0 forever

## Common Issues

### OCI Capacity Errors

Oracle's free-tier ARM instances are in high demand. Use the retry script:

```bash
just retry-compute
```

This will automatically retry every 5 minutes. Best times:
- Early morning (3-6 AM ET)
- Late night (11 PM - 2 AM ET)  
- Weekends

See [docs/RETRY-GUIDE.md](docs/RETRY-GUIDE.md) for details.

### Authentication Issues

```bash
# Verify configuration
just validate

# Re-fetch secrets from Bitwarden
just fetch-secrets
```

### Terraform Cache Issues

```bash
# Clean all caches
just clean

# Re-initialize
cd terragrunt/oci/compute_base
terragrunt init
```

More solutions in [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)

## Documentation

- **[Setup Guide](docs/SETUP.md)** - Step-by-step installation
- **[Region Policy](docs/REGION-POLICY.md)** - Critical: us-ashburn-1 ONLY
- **[Retry Guide](docs/RETRY-GUIDE.md)** - Handling capacity issues
- **[Troubleshooting](docs/TROUBLESHOOTING.md)** - Common problems and solutions
- **[Monitoring](docs/MONITORING.md)** - Grafana Cloud integration
- **[Applications](docs/APPLICATIONS.md)** - Deploy and manage apps
- **[GitHub Actions](docs/GITHUB-ACTIONS.md)** - CI/CD automation

## Security

- **Secrets Management**: Bitwarden CLI integration
- **Network Security**: Tailscale mesh VPN
- **Zero Public Exposure**: Optional Cloudflare Tunnels
- **Pre-commit Hooks**: Automated security scanning
- **GitLeaks**: Prevents secret commits

Run security scan:
```bash
just security-scan
```

## Optional Integrations

All free tier:
- **[Tailscale](https://tailscale.com/)** - Zero-trust networking (100 devices)
- **[Cloudflare](https://www.cloudflare.com/)** - Tunnels & DNS (unlimited bandwidth)
- **[Grafana Cloud](https://grafana.com/products/cloud/)** - Monitoring (10k metrics, 50GB logs)

Setup:
```bash
just setup-cloudflare
just setup-grafana
```

## Development

```bash
# Format Terraform files
just fmt

# Validate all modules
just validate-modules

# Update tools
just update-tools

# Run pre-commit checks
pre-commit run --all-files
```

## Contributing

This is a personal infrastructure project, but contributions are welcome:

1. Open an issue to discuss changes
2. Fork and create a feature branch
3. Submit a PR with clear description

## Deployment Workflows

### Development Stack
```bash
just dev-deploy       # compute_base + k3s
```

### Gaming Stack
```bash
just gaming-deploy    # compute_base + minecraft
```

### Full Application Stack
```bash
just full-deploy      # compute_base + k3s + charts
```

## Cost Tracking

```bash
just cost
# Output: $0.00 forever! ✨
```

## Support

- **Documentation**: Check [docs/](docs/) directory
- **Issues**: Use GitHub Issues for bugs
- **Discussions**: GitHub Discussions for questions

## License

MIT License - See LICENSE file for details

## Acknowledgments

Built with:
- [OpenTofu](https://opentofu.org/) - Infrastructure as Code
- [Terragrunt](https://terragrunt.gruntwork.io/) - DRY Terraform
- [Oracle Cloud](https://www.oracle.com/cloud/) - Always-free infrastructure
- [just](https://github.com/casey/just) - Command runner

---

**Status**: ✅ Active • **Stability**: Production • **Cost**: $0/month Forever

**Quick Links**: [Setup](docs/SETUP.md) | [Troubleshooting](docs/TROUBLESHOOTING.md) | [Architecture](docs/README.md) | [Just Commands](#common-commands)