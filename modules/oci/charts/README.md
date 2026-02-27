# OCI Charts Module

This module installs various Helm charts on top of an existing K3s Kubernetes cluster running on Oracle Cloud Infrastructure (OCI). It provides a flexible, modular approach to deploying infrastructure components, monitoring tools, and self-hosted applications.

## Overview

The charts module is designed to work alongside the `k3s` workload module, allowing you to install and manage Helm charts on your Kubernetes cluster after K3s has been deployed on the compute instances.

## Features

- **Modular Design**: Enable or disable individual charts as needed
- **Infrastructure Components**: Ingress controllers, certificate management, databases
- **Monitoring Stack**: Grafana Agent and Grafana dashboard for observability
- **Self-hosted Applications**: Pre-configured charts for popular self-hosted apps
- **OCI Integration**: Storage class for OCI block volumes
- **Flexible Configuration**: Override values for any chart

## Prerequisites

1. A functioning K3s cluster deployed via the `k3s` module
2. Valid kubeconfig file with access to the cluster
3. Helm and Kubernetes providers configured in Terraform

## Available Charts

### Infrastructure Charts

| Chart | Purpose | Default Version |
|-------|---------|----------------|
| **Traefik** | Modern HTTP reverse proxy and load balancer | 25.0.0 |
| **Cert Manager** | Automatic SSL certificate management | v1.13.0 |
| **NGINX Ingress** | Alternative ingress controller | 4.8.0 |
| **PostgreSQL** | Production-ready PostgreSQL database | 12.12.0 |

### Monitoring Charts

| Chart | Purpose | Default Version |
|-------|---------|----------------|
| **Grafana Agent** | Lightweight metrics collector | 0.32.0 |
| **Grafana** | Metrics visualization dashboard | 7.0.0 |

### Application Charts

| Chart | Purpose | Location |
|-------|---------|----------|
| **LubeLogger** | Vehicle maintenance tracker | Local chart |
| **Audiobookshelf** | Audiobook and podcast server | Local chart |
| **Calibre** | Ebook library management | Local chart |

## Usage

### Basic Example

```hcl
module "charts" {
  source = "../../modules/oci/charts"
  
  enabled = true
  
  # Infrastructure
  enable_ingress_nginx = true
  enable_cert_manager  = true
  enable_postgresql    = true
  
  # Applications
  enable_lubelogger = true
  
  # Namespace configuration
  namespace = "selfhosted"
  
  # Helm timeout (in seconds)
  helm_timeout = 600
}
```

### Advanced Example with Custom Values

```hcl
module "charts" {
  source = "../../modules/oci/charts"
  
  enabled = true
  
  # Infrastructure
  enable_ingress_nginx = true
  ingress_nginx_values_file = "${path.module}/values/infrastructure/ingress-nginx.yaml"
  
  enable_postgresql = true
  postgresql_values_file = "${path.module}/values/infrastructure/postgresql.yaml"
  
  # Monitoring
  enable_grafana_agent = true
  grafana_agent_values_file = "${path.module}/helm-charts/grafana-agent/grafana-agent-values.yaml"
  
  enable_grafana = true
  
  # Applications
  enable_lubelogger      = true
  lubelogger_values_file = "${path.module}/helm-charts/values/apps/lubelogger.yaml"
  
  enable_audiobookshelf      = true
  audiobookshelf_values_file = "${path.module}/helm-charts/values/apps/audiobookshelf.yaml"
  
  enable_calibre      = true
  calibre_values_file = "${path.module}/helm-charts/values/apps/calibre.yaml"
}
```

### With Terragrunt

```hcl
# terragrunt.hcl
terraform {
  source = "git::https://github.com/your-org/always-free-cloud.git//modules/oci/charts"
}

dependency "k3s" {
  config_path = "../k3s"
}

inputs = {
  enabled = true
  
  # Use kubeconfig from k3s module
  kubeconfig_path = dependency.k3s.outputs.kubeconfig_path
  
  # Infrastructure
  enable_ingress_nginx = true
  enable_cert_manager  = true
  
  # Applications
  enable_lubelogger = true
  enable_audiobookshelf = true
  
  namespace = "selfhosted"
}
```

## Variables

### Core Configuration

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `enabled` | bool | `true` | Enable or disable the entire charts module |
| `namespace` | string | `"selfhosted"` | Kubernetes namespace for self-hosted applications |
| `create_storage_class` | bool | `true` | Create OCI block volume storage class |
| `helm_timeout` | number | `600` | Timeout for Helm chart installations (seconds) |
| `kubeconfig_path` | string | `"~/.kube/config"` | Path to kubeconfig file |

### Infrastructure Charts

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `enable_traefik` | bool | `false` | Enable Traefik ingress controller |
| `traefik_version` | string | `"25.0.0"` | Traefik Helm chart version |
| `traefik_values_override` | string | `""` | Custom values YAML for Traefik |
| `enable_cert_manager` | bool | `false` | Enable Cert Manager |
| `cert_manager_version` | string | `"v1.13.0"` | Cert Manager version |
| `enable_ingress_nginx` | bool | `false` | Enable NGINX Ingress |
| `ingress_nginx_version` | string | `"4.8.0"` | NGINX Ingress version |
| `ingress_nginx_values_file` | string | `""` | Path to custom values file |
| `enable_postgresql` | bool | `false` | Enable PostgreSQL database |
| `postgresql_version` | string | `"12.12.0"` | PostgreSQL version |
| `postgresql_values_file` | string | `""` | Path to custom values file |

### Monitoring Charts

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `enable_grafana_agent` | bool | `false` | Enable Grafana Agent |
| `grafana_agent_version` | string | `"0.32.0"` | Grafana Agent version |
| `grafana_agent_values_file` | string | `""` | Path to custom values file |
| `enable_grafana` | bool | `false` | Enable Grafana dashboard |
| `grafana_version` | string | `"7.0.0"` | Grafana version |

### Application Charts

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `enable_lubelogger` | bool | `false` | Enable LubeLogger |
| `lubelogger_values_file` | string | `""` | Path to custom values file |
| `enable_audiobookshelf` | bool | `false` | Enable Audiobookshelf |
| `audiobookshelf_values_file` | string | `""` | Path to custom values file |
| `enable_calibre` | bool | `false` | Enable Calibre |
| `calibre_values_file` | string | `""` | Path to custom values file |

## Outputs

### Primary Outputs

| Output | Description |
|--------|-------------|
| `namespace` | Kubernetes namespace for self-hosted applications |
| `storage_class_name` | Name of the OCI block volume storage class |
| `installed_charts` | List of all installed Helm charts |
| `charts_summary` | Summary of installed charts by category |

### Status Outputs

Each chart has a corresponding `*_status` output that provides:
- `enabled`: Whether the chart is enabled
- `installed`: Whether the chart was successfully installed
- `name`: Helm release name
- `namespace`: Kubernetes namespace
- `version`: Chart version (for external charts)

Example: `traefik_status`, `cert_manager_status`, `lubelogger_status`, etc.

## Helper Scripts

The module includes several helper scripts for managing applications and secrets:

### Available Scripts

- `deploy.sh` - Main deployment script for all charts
- `deploy-app.sh` - Deploy a specific application
- `create-app.sh` - Create a new application from template
- `manage-app-secrets.sh` - Manage application secrets
- `setup-database-secrets.sh` - Set up database credentials
- `validate-helmfile.sh` - Validate helmfile configurations
- `validate-secrets.sh` - Validate required secrets
- `check-resources.sh` - Check cluster resource usage

### Using Scripts

```bash
# Deploy all enabled charts
cd helm-charts
./deploy.sh

# Deploy a specific app
./deploy-app.sh lubelogger

# Create a new app from template
./create-app.sh myapp

# Set up database secrets
./setup-database-secrets.sh
```

## Storage

The module creates an OCI Block Volume storage class that integrates with Oracle Cloud's CSI driver. This storage class:

- Uses `ext4` filesystem
- Has `Retain` reclaim policy (data is preserved when PVC is deleted)
- Supports volume expansion
- Uses `WaitForFirstConsumer` volume binding mode (volume is created in the same availability domain as the pod)
- Is set as the default storage class

### Using Storage in Your Applications

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: myapp-data
spec:
  accessModes:
    - ReadWriteOnce
  storageClassName: oci-bv
  resources:
    requests:
      storage: 50Gi
```

## Monitoring

### Setting Up Grafana Cloud Integration

The module supports integration with Grafana Cloud for centralized monitoring:

1. Create a Grafana Cloud account
2. Get your API key and metrics endpoint
3. Configure Grafana Agent with your credentials:

```bash
./helm-charts/grafana-agent/deploy-grafana-agent.sh
```

4. Update the values file with your credentials (stored as secrets)

See [helm-charts/ADD_MONITORING.md](./helm-charts/ADD_MONITORING.md) for detailed instructions.

## Custom Values Files

You can customize any chart by providing a values file:

1. Create a values file in the appropriate location:
   - Infrastructure: `helm-charts/values/infrastructure/`
   - Applications: `helm-charts/values/apps/`
   - Monitoring: `helm-charts/values/monitoring/`

2. Reference the values file in your Terraform/Terragrunt configuration:

```hcl
enable_postgresql = true
postgresql_values_file = "${path.module}/helm-charts/values/infrastructure/postgresql.yaml"
```

## Best Practices

1. **Enable Only What You Need**: Start with minimal charts and add more as needed
2. **Resource Limits**: Always set appropriate resource limits in your values files for the free tier
3. **Persistent Storage**: Use the OCI block volume storage class for data that needs to persist
4. **Secrets Management**: Use Kubernetes secrets for sensitive data, not plain values files
5. **Monitoring**: Enable Grafana Agent to track resource usage and stay within free tier limits
6. **Ingress**: Choose either Traefik or NGINX Ingress, not both
7. **Updates**: Pin chart versions in production; test updates in a separate environment first

## Resource Considerations for Free Tier

Oracle Cloud's free tier includes:
- 4 OCPU ARM instances
- 24 GB RAM total
- 200 GB total storage

When deploying charts, ensure total resource requests don't exceed:
- ~20 GB RAM (leaving headroom for system processes)
- ~3.5 OCPU equivalent

Example resource allocation:
- K3s system components: ~2 GB RAM
- Ingress controller: ~256 MB RAM
- PostgreSQL: ~512 MB RAM
- Applications: ~1 GB RAM each
- Monitoring: ~512 MB RAM

## Troubleshooting

### Chart Installation Fails

```bash
# Check Helm release status
helm list -A

# Check pod status
kubectl get pods -A

# View pod logs
kubectl logs -n <namespace> <pod-name>

# Check events
kubectl get events -n <namespace> --sort-by='.lastTimestamp'
```

### Insufficient Resources

```bash
# Check node resources
kubectl top nodes

# Check pod resources
kubectl top pods -A

# Check resource requests/limits
kubectl describe nodes
```

### Storage Issues

```bash
# Check PVCs
kubectl get pvc -A

# Check PVs
kubectl get pv

# Check storage class
kubectl get storageclass
```

## Integration with Other Modules

This module is designed to work with:

1. **compute_base**: Provides the compute instances
2. **k3s**: Installs K3s on the compute instances
3. **charts**: (This module) Installs applications on K3s

### Typical Deployment Flow

```
1. Deploy compute_base module (creates instances)
2. Deploy k3s module (installs K3s)
3. Deploy charts module (installs applications)
```

## Migration from k3s_original

If you're migrating from the `k3s_original` module:

1. The helm-charts directory has been moved to this module
2. Charts are now individually enabled via variables
3. Provider configuration is now separate from infrastructure
4. Use the `enabled` variable to enable/disable the entire module

## Contributing

When adding new charts:

1. Add the chart to the appropriate section in `main.tf`
2. Add enable flag and configuration variables to `vars.tf`
3. Add status output to `outputs.tf`
4. Update this README with chart information
5. Add any custom values files to `helm-charts/values/`

## License

This module is part of the always-free-cloud project and follows the same license.

## References

- [K3s Documentation](https://docs.k3s.io/)
- [Helm Documentation](https://helm.sh/docs/)
- [Oracle Cloud Infrastructure Documentation](https://docs.oracle.com/en-us/iaas/Content/home.htm)
- [OCI CSI Driver](https://github.com/oracle/oci-cloud-controller-manager)