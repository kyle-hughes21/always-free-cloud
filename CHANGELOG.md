# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added - 2024-12-23

#### New Charts Module
- Created dedicated `modules/oci/charts/` module for Helm chart deployments
- Added comprehensive module documentation (`README.md`, `QUICKSTART.md`)
- Moved all helm charts from `k3s_original` to `charts` module
- Added support for individual chart enable/disable via variables
- Added status outputs for all charts
- Added custom values file support for all charts
- Added inline values override support

#### Infrastructure Charts
- Traefik ingress controller support
- NGINX Ingress Controller support
- Cert Manager for SSL certificate management
- PostgreSQL database support

#### Monitoring Charts
- Grafana Agent for metrics collection
- Grafana dashboard support

#### Application Charts
- LubeLogger (vehicle maintenance tracker)
- Audiobookshelf (audiobook/podcast server)
- Calibre (ebook library management)

#### Helper Scripts (Preserved from k3s_original)
- `deploy.sh` - Deploy all configured applications
- `deploy-app.sh` - Deploy specific application
- `create-app.sh` - Create new application from template
- `manage-app-secrets.sh` - Manage application secrets
- `setup-database-secrets.sh` - Set up database credentials
- `validate-helmfile.sh` - Validate helmfile configurations
- `validate-secrets.sh` - Validate required secrets
- `check-resources.sh` - Check cluster resource usage

#### Documentation
- Comprehensive charts module documentation (400+ lines)
- Quick start guide for charts deployment (5-minute setup)
- Updated main project README with current architecture
- Completely rewrote APPLICATIONS.md (500+ lines, charts-focused)
- Updated docs/README.md with new structure
- Added architecture diagrams showing module relationships

### Changed - 2024-12-23

#### Module Architecture
- Split `k3s_original` functionality into `k3s` (cluster) and `charts` (applications)
- Improved separation of concerns: compute → k3s → charts
- Made workload modules mutually exclusive (K3s or Minecraft)
- Charts module now works independently of OCI-specific infrastructure

#### Documentation Updates
- Reorganized documentation structure for clarity
- Updated all references from `k3s_original` to `charts` module
- Consolidated duplicate documentation
- Improved navigation between related docs
- Added clear module hierarchy documentation
- Updated quick start guides with current commands

#### Configuration
- All charts now disabled by default (explicit opt-in)
- Added version pinning for all external charts
- Added timeout configuration for Helm installations
- Improved resource limit documentation

### Removed - 2024-12-23

#### Deprecated Modules
- Removed `modules/oci/k3s_original/` (replaced by k3s + charts)
- Removed monolithic k3s deployment approach

#### Cleanup
- Removed `.terragrunt-cache` directories
- Removed `.terraform` directories from version control
- Removed redundant documentation files:
  - `CHANGES.md` (replaced by CHANGELOG.md)
  - `docs/MODULE_UPDATE.md` (information merged into other docs)
  - `modules/oci/charts/MIGRATION.md` (not needed for fresh installs)

#### Documentation Consolidation
- Merged duplicate content from various READMEs
- Removed outdated references to old module structure
- Cleaned up broken links between documents

### Fixed - 2024-12-23

- Fixed documentation paths referencing non-existent modules
- Updated all helm chart paths to new location
- Corrected terragrunt dependency paths
- Fixed broken links in documentation
- Updated architecture diagrams to reflect current structure

## Module Structure After Changes

```
modules/oci/
├── compute_base/      # Compute instances, networking, security (unchanged)
├── k3s/               # K3s installation only (workload)
├── minecraft_server/  # Minecraft server (alternative workload)
├── charts/            # NEW - Helm chart deployments for K3s
│   ├── main.tf
│   ├── vars.tf
│   ├── outputs.tf
│   ├── versions.tf
│   ├── README.md
│   ├── QUICKSTART.md
│   └── helm-charts/   # Moved from k3s_original
├── network/           # Advanced networking (unchanged)
└── storage/           # Storage management (unchanged)
```

## Deployment Flow After Changes

1. **compute_base** - Creates compute infrastructure
2. **k3s** OR **minecraft_server** - Choose workload
3. **charts** (if K3s) - Deploy applications

## Benefits of Changes

### For Users
- **Clearer Structure**: Each module has a single responsibility
- **Easier to Understand**: Documentation matches actual module structure
- **More Flexible**: Enable/disable applications independently
- **Better Testing**: Test apps without recreating cluster
- **Easier Updates**: Update applications without touching infrastructure

### For Developers
- **Modular Design**: Easier to add new applications
- **Reusable**: Charts module works with any K3s cluster
- **Maintainable**: Clear separation between infrastructure and applications
- **Testable**: Each module can be tested independently

### For Operations
- **Resource Management**: Clear visibility into what each module consumes
- **Deployment Control**: Granular control over what gets deployed
- **Troubleshooting**: Easier to isolate and fix issues
- **Documentation**: Comprehensive guides for each component

## Migration Notes

If you were using `k3s_original`:
1. The module has been removed
2. Use `k3s` module for cluster installation
3. Use `charts` module for application deployment
4. All functionality preserved, just reorganized
5. No data loss - PVCs and configurations are preserved

## Breaking Changes

- **Module Path Changes**: `k3s_original` → `k3s` + `charts`
- **Configuration Split**: K3s config and charts config now separate
- **Variable Changes**: Chart-specific variables moved to charts module

## Version Information

- **Terraform/OpenTofu**: >= 1.5.0
- **Terragrunt**: Latest (via tgenv)
- **Helm Provider**: ~> 2.0
- **Kubernetes Provider**: ~> 2.0
- **OCI Provider**: ~> 5.0

## Documentation Structure After Changes

```
docs/
├── README.md              # Updated documentation index
├── SETUP.md              # Complete setup guide
├── APPLICATIONS.md       # Completely rewritten for charts module
├── MONITORING.md         # Grafana Cloud integration
├── GITHUB-ACTIONS.md     # CI/CD automation
├── TROUBLESHOOTING.md    # Common issues
├── GCP-SETUP.md          # GCP configuration
└── GRAFANA-CLOUD.md      # Grafana specifics

modules/oci/charts/
├── README.md             # NEW - Comprehensive module guide
├── QUICKSTART.md         # NEW - 5-minute setup guide
└── helm-charts/
    ├── README.md         # Helm chart management
    └── ADD_MONITORING.md # Monitoring integration
```

## Support

- **Documentation**: See `docs/` directory for comprehensive guides
- **Issues**: Report bugs via GitHub Issues
- **Questions**: Check documentation first, then open a discussion
- **Contributing**: PRs welcome for documentation improvements

## Acknowledgments

- Built with OpenTofu (Terraform fork)
- Orchestrated with Terragrunt
- Deployed on Oracle Cloud Infrastructure
- Monitored with Grafana Cloud

---

**Project Status**: Active Development  
**Stability**: Beta  
**Cost**: $0/month Forever (uses only free-tier services)