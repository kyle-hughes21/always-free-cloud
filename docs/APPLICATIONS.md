# Application Deployment on K3s

This guide covers deploying applications on your K3s cluster using the charts module.

## Overview

Applications are deployed on K3s using the **charts module**, which manages Helm chart installations. The module provides:

- Pre-configured applications ready to deploy
- Infrastructure components (ingress, SSL, databases)
- Monitoring stack integration
- Easy enable/disable via configuration

## Prerequisites

1. **compute_base module deployed** - Compute instances running
2. **k3s module deployed** - Kubernetes cluster installed
3. **Valid kubeconfig** - Access to the cluster
4. **Charts module configured** - Terragrunt or Terraform configuration ready

## Deployment Methods

### Method 1: Terragrunt Configuration (Recommended)

The easiest way to deploy applications is through Terragrunt configuration.

#### Basic Setup

Create `terragrunt/oci/charts/terragrunt.hcl`:

```hcl
terraform {
  source = "../../../modules/oci/charts"
}

dependency "k3s" {
  config_path = "../k3s"
}

inputs = {
  enabled = true
  
  # Infrastructure
  enable_ingress_nginx = true
  enable_cert_manager  = true
  enable_postgresql    = true
  
  # Applications
  enable_lubelogger     = true
  enable_audiobookshelf = true
  enable_calibre        = true
  
  namespace = "selfhosted"
}
```

#### Deploy

```bash
cd terragrunt/oci/charts
terragrunt apply
```

### Method 2: Helm Scripts (Manual)

For direct Helm management, use the helper scripts in the charts module.

```bash
cd modules/oci/charts/helm-charts

# Deploy all configured apps
./deploy.sh

# Deploy specific application
./deploy-app.sh lubelogger

# Create new application from template
./create-app.sh myapp
```

## Available Applications

### Pre-configured Applications

These applications have Helm charts included in the charts module:

| Application | Category | Description | Enable Flag |
|-------------|----------|-------------|-------------|
| **LubeLogger** | Productivity | Vehicle maintenance tracker | `enable_lubelogger` |
| **Audiobookshelf** | Media | Audiobook and podcast server | `enable_audiobookshelf` |
| **Calibre** | Media | eBook library management | `enable_calibre` |

### Infrastructure Components

| Component | Description | Enable Flag |
|-----------|-------------|-------------|
| **NGINX Ingress** | HTTP routing and load balancing | `enable_ingress_nginx` |
| **Traefik** | Alternative ingress controller | `enable_traefik` |
| **Cert Manager** | Automatic SSL certificates | `enable_cert_manager` |
| **PostgreSQL** | Database for applications | `enable_postgresql` |

### Monitoring Stack

| Component | Description | Enable Flag |
|-----------|-------------|-------------|
| **Grafana Agent** | Metrics collector for Grafana Cloud | `enable_grafana_agent` |
| **Grafana** | Metrics visualization dashboard | `enable_grafana` |

## Configuration Examples

### Minimal Configuration

Just an ingress controller and one application:

```hcl
inputs = {
  enabled = true
  enable_ingress_nginx = true
  enable_lubelogger    = true
}
```

### Full Stack

Everything including monitoring:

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

### Custom Values

Override default values with custom configuration:

```hcl
inputs = {
  enabled = true
  
  enable_postgresql = true
  postgresql_values_file = "${path.module}/custom-values/postgresql.yaml"
  
  enable_lubelogger = true
  lubelogger_values_file = "${path.module}/custom-values/lubelogger.yaml"
}
```

## Custom Applications

### Using Helm Scripts

Deploy any Docker image as a Kubernetes application:

```bash
cd modules/oci/charts/helm-charts

# Syntax
./deploy-app.sh <name> <image> <port> <domain> [database]

# Examples
./deploy-app.sh nextcloud nextcloud:latest 80 nextcloud.example.com postgres
./deploy-app.sh gitea gitea/gitea:latest 3000 git.example.com postgres
./deploy-app.sh jellyfin jellyfin/jellyfin:latest 8096 media.example.com
./deploy-app.sh vaultwarden vaultwarden/server:latest 80 vault.example.com
```

### Adding Permanent Applications

To add an application to the charts module:

1. **Create Helm chart directory**:
   ```bash
   cd modules/oci/charts/helm-charts
   ./create-app.sh myapp
   ```

2. **Edit the chart**:
   ```bash
   cd myapp
   # Edit Chart.yaml, values.yaml, templates/
   ```

3. **Add to module** (optional for permanent deployment):
   
   Edit `modules/oci/charts/main.tf`:
   ```hcl
   resource "helm_release" "myapp" {
     count     = var.enabled && var.enable_myapp ? 1 : 0
     name      = "myapp"
     namespace = kubernetes_namespace.selfhosted[0].metadata[0].name
     chart     = "${path.module}/helm-charts/myapp"
     
     timeout = var.helm_timeout
     
     depends_on = [kubernetes_namespace.selfhosted]
   }
   ```
   
   Add variable in `modules/oci/charts/vars.tf`:
   ```hcl
   variable "enable_myapp" {
     description = "Enable MyApp"
     type        = bool
     default     = false
   }
   ```

## Application Management

### Accessing Applications

#### Via Port Forward (Quick Access)

```bash
# Forward to local machine
kubectl port-forward -n selfhosted svc/lubelogger 8080:80

# Access at http://localhost:8080
```

#### Via Ingress (Production)

1. Ensure ingress controller is deployed:
   ```hcl
   enable_ingress_nginx = true
   ```

2. Configure DNS to point to your cluster

3. Access via domain name

#### Via Tailscale (Secure Remote)

If Tailscale is configured on the K3s nodes:

```bash
# Get node IP in Tailscale network
tailscale status

# Access services via NodePort
http://<tailscale-ip>:<nodeport>
```

### Checking Application Status

```bash
# List all Helm releases
helm list -A

# Check pods
kubectl get pods -n selfhosted

# Check services
kubectl get svc -n selfhosted

# Check ingress routes
kubectl get ingress -A
```

### Viewing Logs

```bash
# Application logs
kubectl logs -n selfhosted -l app=lubelogger -f

# All pods in namespace
kubectl logs -n selfhosted --all-containers -f

# Specific pod
kubectl logs -n selfhosted <pod-name>
```

### Scaling Applications

```bash
# Scale deployment
kubectl scale deployment lubelogger -n selfhosted --replicas=2

# Update via Helm
helm upgrade lubelogger modules/oci/charts/helm-charts/lubelogger \
  --set replicaCount=2 \
  -n selfhosted
```

## Database Setup

### PostgreSQL Configuration

Enable PostgreSQL in the charts module:

```hcl
enable_postgresql = true
postgresql_values_file = "${path.module}/values/postgresql.yaml"
```

Example `values/postgresql.yaml`:

```yaml
auth:
  postgresPassword: "changeme"
  database: "myapp"
  
primary:
  resources:
    requests:
      memory: "512Mi"
      cpu: "250m"
    limits:
      memory: "1Gi"
      cpu: "500m"
      
  persistence:
    enabled: true
    size: 20Gi
    storageClass: "oci-bv"
```

### Setting Up Application Databases

```bash
cd modules/oci/charts/helm-charts

# Interactive setup
./setup-database-secrets.sh

# This will:
# 1. Create database
# 2. Create user
# 3. Store credentials in Kubernetes secrets
```

### Connecting Applications to Database

Applications can access PostgreSQL at:
- **Host**: `postgresql.selfhosted.svc.cluster.local`
- **Port**: `5432`
- **Credentials**: Stored in Kubernetes secrets

## Storage and Persistence

### Using Persistent Volumes

The charts module creates an OCI block volume storage class. Use it in your applications:

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: myapp-data
  namespace: selfhosted
spec:
  accessModes:
    - ReadWriteOnce
  storageClassName: oci-bv
  resources:
    requests:
      storage: 50Gi
```

### Storage Best Practices

1. **Set appropriate sizes**: Don't exceed 200GB total across all PVCs
2. **Use storage class**: Always specify `storageClassName: oci-bv`
3. **Plan for growth**: Volumes can be expanded but not easily shrunk
4. **Backup important data**: PVCs are retained but not automatically backed up

## Resource Management

### Staying Within Free Tier Limits

Oracle Cloud free tier provides:
- 4 OCPU (ARM)
- 24 GB RAM
- 200 GB storage

**Recommended Allocation:**
- K3s system: ~2 GB RAM
- Ingress: ~256 MB RAM
- PostgreSQL: ~512 MB RAM
- Each application: ~512 MB - 1 GB RAM
- Monitoring: ~512 MB RAM
- Buffer: ~4 GB RAM

### Checking Resource Usage

```bash
# Node resources
kubectl top nodes

# Pod resources
kubectl top pods -A

# Use helper script
cd modules/oci/charts/helm-charts
./check-resources.sh
```

### Resource Limits in Values

Always set resource limits in your Helm values:

```yaml
resources:
  requests:
    memory: "512Mi"
    cpu: "250m"
  limits:
    memory: "1Gi"
    cpu: "500m"
```

## Secrets Management

### Creating Secrets

```bash
cd modules/oci/charts/helm-charts

# Interactive secret management
./manage-app-secrets.sh

# Or manually
kubectl create secret generic myapp-secrets \
  --from-literal=password=changeme \
  -n selfhosted
```

### Using Secrets in Applications

Reference secrets in your Helm chart:

```yaml
env:
  - name: DATABASE_PASSWORD
    valueFrom:
      secretKeyRef:
        name: myapp-secrets
        key: password
```

## Monitoring Applications

### Enabling Monitoring

```hcl
enable_grafana_agent = true
enable_grafana       = true
```

### Adding Application Metrics

See [MONITORING.md](MONITORING.md) for detailed setup.

Quick example - add annotations to your pods:

```yaml
annotations:
  prometheus.io/scrape: "true"
  prometheus.io/port: "8080"
  prometheus.io/path: "/metrics"
```

## Troubleshooting

### Application Won't Start

```bash
# Check pod status
kubectl get pods -n selfhosted

# Describe pod for events
kubectl describe pod <pod-name> -n selfhosted

# Check logs
kubectl logs <pod-name> -n selfhosted
```

### Application Can't Access Database

```bash
# Verify PostgreSQL is running
kubectl get pods -n selfhosted -l app=postgresql

# Check PostgreSQL logs
kubectl logs -n selfhosted -l app=postgresql

# Test connection from pod
kubectl exec -it <app-pod> -n selfhosted -- sh
# Inside pod:
nc -zv postgresql.selfhosted.svc.cluster.local 5432
```

### Insufficient Resources

```bash
# Check what's using resources
kubectl top pods -A

# Disable non-essential apps
# Update terragrunt.hcl:
enable_grafana = false
enable_audiobookshelf = false

# Apply changes
terragrunt apply
```

### Ingress Not Working

```bash
# Check ingress controller
kubectl get pods -n ingress-nginx

# Check ingress resources
kubectl get ingress -A

# View ingress logs
kubectl logs -n ingress-nginx -l app.kubernetes.io/component=controller
```

## Best Practices

1. **Start Small**: Begin with one or two apps, add more as needed
2. **Monitor Resources**: Regularly check usage with `kubectl top`
3. **Set Limits**: Always define resource requests and limits
4. **Use Secrets**: Never hardcode passwords in values files
5. **Enable Monitoring**: Track application health and performance
6. **Regular Backups**: Back up persistent data and configurations
7. **Version Control**: Keep custom values files in git
8. **Test Changes**: Test configuration changes in a development setup first

## Next Steps

- [Set up monitoring](MONITORING.md) to track application health
- [Configure GitHub Actions](GITHUB-ACTIONS.md) for automated deployments
- Check [Troubleshooting](TROUBLESHOOTING.md) for common issues
- Review [Charts Module README](../modules/oci/charts/README.md) for advanced usage

## Additional Resources

- [Helm Documentation](https://helm.sh/docs/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [K3s Documentation](https://docs.k3s.io/)
- [Charts Module README](../modules/oci/charts/README.md)
- [Charts Quick Start](../modules/oci/charts/QUICKSTART.md)