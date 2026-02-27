# Charts Module - Quick Start Guide

## What is This?

The charts module deploys Helm charts (applications) on top of your K3s Kubernetes cluster. It's designed to work with the OCI free tier and provides pre-configured applications that are ready to use.

## Prerequisites

Before using this module, you must have:

1. **compute_base module deployed** - Creates the compute instances
2. **k3s module deployed** - Installs Kubernetes on the instances
3. **Valid kubeconfig** - Located at `~/.kube/config` or specified path

## 5-Minute Setup

### 1. Create Terragrunt Configuration

Create `terragrunt.hcl` in your charts directory:

```hcl
terraform {
  source = "git::https://github.com/YOUR-ORG/always-free-cloud.git//modules/oci/charts"
}

dependency "k3s" {
  config_path = "../k3s"
}

inputs = {
  enabled = true
  
  # Start with just an ingress controller
  enable_ingress_nginx = true
  
  # Add an application
  enable_lubelogger = true
  
  namespace = "selfhosted"
}
```

### 2. Deploy

```bash
cd your-charts-directory
terragrunt apply
```

### 3. Verify

```bash
# Check if charts are installed
helm list -A

# Check if pods are running
kubectl get pods -A

# Check ingress
kubectl get ingress -A
```

## Common Configurations

### Minimal (Ingress Only)

```hcl
inputs = {
  enabled = true
  enable_ingress_nginx = true
}
```

### Single Application

```hcl
inputs = {
  enabled = true
  enable_ingress_nginx = true
  enable_lubelogger    = true
}
```

### With Database

```hcl
inputs = {
  enabled = true
  enable_ingress_nginx = true
  enable_postgresql    = true
  enable_lubelogger    = true
}
```

### Full Stack with Monitoring

```hcl
inputs = {
  enabled = true
  
  # Infrastructure
  enable_ingress_nginx = true
  enable_cert_manager  = true
  enable_postgresql    = true
  
  # Monitoring
  enable_grafana_agent = true
  enable_grafana       = true
  
  # Applications
  enable_lubelogger     = true
  enable_audiobookshelf = true
  enable_calibre        = true
}
```

## Available Charts

| Chart | Category | Description |
|-------|----------|-------------|
| `ingress_nginx` | Infrastructure | HTTP routing and load balancing |
| `traefik` | Infrastructure | Alternative ingress controller |
| `cert_manager` | Infrastructure | Automatic SSL certificates |
| `postgresql` | Infrastructure | Database |
| `grafana_agent` | Monitoring | Metrics collector |
| `grafana` | Monitoring | Dashboard |
| `lubelogger` | Application | Vehicle maintenance tracker |
| `audiobookshelf` | Application | Audiobook/podcast server |
| `calibre` | Application | Ebook library |

## Custom Configuration

### Using Custom Values Files

```hcl
inputs = {
  enabled = true
  
  enable_postgresql = true
  postgresql_values_file = "${path.module}/custom-postgres-values.yaml"
}
```

### Inline Values Override

```hcl
inputs = {
  enabled = true
  
  enable_postgresql = true
  postgresql_values_override = <<EOF
primary:
  resources:
    requests:
      memory: "512Mi"
      cpu: "250m"
EOF
}
```

## Helper Scripts

The module includes helper scripts in `helm-charts/`:

```bash
cd modules/oci/charts/helm-charts

# Check cluster resources
./check-resources.sh

# Deploy a specific app manually
./deploy-app.sh lubelogger

# Set up database secrets
./setup-database-secrets.sh

# Validate configuration
./validate-secrets.sh
```

## Accessing Your Applications

After deployment, applications are available via:

1. **NodePort** - Direct access via node IP
2. **Ingress** - HTTP/HTTPS via domain name
3. **Port Forward** - `kubectl port-forward`
4. **Tailscale** - Private mesh network

Example:
```bash
# Port forward to access locally
kubectl port-forward -n selfhosted svc/lubelogger 8080:80

# Then visit http://localhost:8080
```

## Resource Usage

Keep track of resources to stay within free tier limits:

```bash
# Check node resources
kubectl top nodes

# Check pod resources
kubectl top pods -A

# Use the helper script
cd helm-charts && ./check-resources.sh
```

## Troubleshooting

### Charts Won't Install

```bash
# Check Helm releases
helm list -A

# Check pod status
kubectl get pods -A

# View specific pod logs
kubectl logs -n <namespace> <pod-name>
```

### Insufficient Resources

```bash
# Check what's using resources
kubectl top pods -A

# Disable non-essential charts
# In your terragrunt.hcl, set to false:
enable_grafana = false
```

### Connection Issues

```bash
# Verify kubeconfig
kubectl cluster-info

# Test connection
kubectl get nodes

# Check ingress
kubectl get ingress -A
```

## Next Steps

1. **Add Monitoring** - Enable Grafana Agent for observability
2. **Set up SSL** - Enable Cert Manager for automatic certificates
3. **Add More Apps** - Enable additional applications as needed
4. **Custom Apps** - Use the helper scripts to add your own charts

## Documentation

- [Full Module README](./README.md) - Comprehensive guide
- [Migration Guide](./MIGRATION.md) - Migrating from k3s_original
- [Helm Charts README](./helm-charts/README.md) - Managing applications

## Need Help?

- Check [TROUBLESHOOTING.md](../../../docs/TROUBLESHOOTING.md)
- Review pod logs: `kubectl logs -n <namespace> <pod-name>`
- Check events: `kubectl get events -n <namespace>`
- Use helper scripts in `helm-charts/` directory