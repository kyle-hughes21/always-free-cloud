# Documentation Index

Complete documentation for the Always-Free Multi-Cloud Infrastructure project.

## Quick Start

New to the project? Start here:

1. **[Setup Guide](SETUP.md)** - Complete installation and configuration guide
2. **[Troubleshooting](TROUBLESHOOTING.md)** - Common issues and solutions
3. **[Region Policy](REGION-POLICY.md)** - ⚠️ **CRITICAL**: OCI region requirements

## Documentation by Topic

### 🚀 Getting Started

| Document | Description |
|----------|-------------|
| [Setup Guide](SETUP.md) | Step-by-step installation and initial configuration |
| [Region Policy](REGION-POLICY.md) | **MUST READ**: OCI free-tier region requirements (us-ashburn-1 ONLY) |
| [Retry Guide](RETRY-GUIDE.md) | Handling OCI capacity issues and deployment retries |

### 🛠️ Operations

| Document | Description |
|----------|-------------|
| [Troubleshooting](TROUBLESHOOTING.md) | Common problems and their solutions |
| [Monitoring](MONITORING.md) | Setting up Grafana Cloud monitoring |
| [Applications](APPLICATIONS.md) | Managing and deploying applications |
| [GCP Backend Setup](GCP-BACKEND-SETUP.md) | Google Cloud Storage backend configuration |
| [GCP Setup](GCP-SETUP.md) | Google Cloud Platform integration |

### ⚙️ CI/CD & Automation

| Document | Description |
|----------|-------------|
| [GitHub Actions](GITHUB-ACTIONS.md) | Automated deployments with GitHub workflows |

### 📦 Module Documentation

Module-specific documentation is located in each module directory:

- **[Compute Base](../modules/oci/compute_base/README.md)** - Foundation infrastructure
- **[K3s](../modules/oci/k3s/README.md)** - Kubernetes cluster
- **[Charts](../modules/oci/charts/README.md)** - Helm chart deployments
- **[Minecraft Server](../modules/oci/minecraft_server/README.md)** - Minecraft deployment
- **[Network](../modules/oci/network/README.md)** - Advanced networking
- **[Storage](../modules/oci/storage/README.md)** - Block volume management

### 🗂️ Archive

Historical and reference documents (not needed for day-to-day use):

- [archive/DEPLOYMENT-COMPLETE-STATUS.md](archive/DEPLOYMENT-COMPLETE-STATUS.md)
- [archive/DEPLOYMENT-SUMMARY.md](archive/DEPLOYMENT-SUMMARY.md)
- [archive/FINAL-DEPLOYMENT-STATUS.md](archive/FINAL-DEPLOYMENT-STATUS.md)
- [archive/VERIFICATION-COMPLETE.md](archive/VERIFICATION-COMPLETE.md)
- [archive/GCP-QUICK-REFERENCE.txt](archive/GCP-QUICK-REFERENCE.txt)
- [archive/CLEANUP_SUMMARY.txt](archive/CLEANUP_SUMMARY.txt)

## Common Tasks

### Initial Setup
```bash
just setup              # Install dependencies and hooks
just setup-secrets      # Configure secrets in Bitwarden
just validate           # Verify configuration
```

### Deployment
```bash
just deploy-oci         # Deploy compute infrastructure
just deploy-k3s         # Deploy Kubernetes cluster
just deploy-minecraft   # Deploy Minecraft server
just deploy-charts      # Deploy Helm applications
```

### Troubleshooting
```bash
just status             # Check deployment status
just validate           # Verify configuration
just fetch-secrets      # Re-fetch secrets
just clean              # Clean caches
just retry-compute      # Retry OCI deployment
```

### Monitoring
```bash
just setup-grafana      # Setup Grafana Cloud
just outputs            # Show infrastructure outputs
just ssh                # SSH into instance
```

## Critical Information

### ⚠️ Region Requirements

**YOU MUST USE `us-ashburn-1` FOR FREE TIER**

Using any other region will result in charges! See [Region Policy](REGION-POLICY.md).

### 🔄 Capacity Issues

OCI free-tier ARM instances are in high demand. If deployment fails with "Out of capacity":

1. Use `just retry-compute` to auto-retry every 5 minutes
2. Try during off-peak hours (3-6 AM ET or 11 PM - 2 AM ET)
3. Weekends often have better availability

See [Retry Guide](RETRY-GUIDE.md) for details.

### 🔐 Security

- Secrets managed via Bitwarden CLI
- Pre-commit hooks prevent secret commits
- GitLeaks integration for security scanning
- Tailscale for zero-trust networking

Run security scan: `just security-scan`

## Free Tier Limits

Stay within these limits to remain free forever:

| Resource | Limit | Notes |
|----------|-------|-------|
| ARM CPUs | 4 OCPU | Ampere A1 |
| RAM | 24 GB | Total across instances |
| Storage | 200 GB | Block volumes |
| Networking | 10 TB/month | Outbound transfer |
| Load Balancer | 1 instance | 10 Mbps bandwidth |

## Support Resources

### Internal Documentation
- [Main README](../README.md) - Project overview and quick start
- [Changelog](../CHANGELOG.md) - Version history and changes
- [Justfile](../justfile) - All available commands

### External Resources
- [OCI Free Tier](https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier.htm) - Official documentation
- [OpenTofu](https://opentofu.org/docs/) - Infrastructure as Code
- [Terragrunt](https://terragrunt.gruntwork.io/docs/) - DRY Terraform orchestration
- [K3s](https://docs.k3s.io/) - Lightweight Kubernetes
- [Bitwarden CLI](https://bitwarden.com/help/cli/) - Secrets management

## Getting Help

1. **Check Documentation**: Search this documentation index
2. **Run Diagnostics**: Use `just validate` and `just status`
3. **Review Logs**: Check Terragrunt output for errors
4. **Consult Troubleshooting**: See [TROUBLESHOOTING.md](TROUBLESHOOTING.md)
5. **Open an Issue**: GitHub Issues for bugs and questions

## Documentation Standards

When contributing documentation:

- Use clear, concise language
- Include code examples where relevant
- Keep commands up-to-date with justfile
- Test all procedures before documenting
- Use proper markdown formatting
- Add entries to this index

## Quick Reference

### File Locations
```
always-free-cloud/
├── justfile                    # All commands
├── README.md                   # Project overview
├── CHANGELOG.md                # Version history
├── docs/                       # This documentation
│   ├── README.md              # This file
│   ├── SETUP.md               # Setup guide
│   ├── TROUBLESHOOTING.md     # Problem solving
│   └── ...                    # Other docs
├── modules/                    # Terraform modules
├── terragrunt/                # Deployment configs
└── scripts/                   # Helper scripts
```

### Environment Variables
```bash
# OCI Credentials (stored in Bitwarden)
OCI_TENANCY_OCID
OCI_USER_OCID
OCI_FINGERPRINT
OCI_PRIVATE_KEY_PATH
OCI_REGION=us-ashburn-1

# GCP Backend (for state storage)
GOOGLE_APPLICATION_CREDENTIALS
GCP_PROJECT_ID
```

### Key Commands
```bash
just                    # Show all commands
just help               # Detailed help
just deploy-oci         # Deploy infrastructure
just status             # Check status
just destroy            # Destroy all (with confirm)
```

---

**Last Updated**: 2024  
**Project Status**: ✅ Active Development  
**Cost**: $0/month Forever