# 📱 Application Deployment

**Deploy and manage applications on your always-free k3s cluster**

## 🚀 Quick Start

Deploy any application in 5 minutes:

```bash
cd modules/oci/k3s/helm-charts

# Deploy popular applications
./deploy-app.sh nextcloud nextcloud:latest 80 nextcloud.yourdomain.com
./deploy-app.sh gitea gitea/gitea:latest 3000 git.yourdomain.com
./deploy-app.sh jellyfin jellyfin/jellyfin:latest 8096 jellyfin.yourdomain.com
./deploy-app.sh vaultwarden vaultwarden/server:latest 80 vault.yourdomain.com

# Deploy all pre-configured applications
./deploy.sh
```

## 🎯 What's Included

### Pre-configured Applications
- **Homer**: Central dashboard at `https://dashboard.yourdomain.com`
- **Code Server**: VS Code in browser at `https://code.yourdomain.com`
- **Calibre**: Ebook library at `https://calibre.yourdomain.com`
- **Audiobookshelf**: Audiobook server at `https://audiobooks.yourdomain.com`
- **LubeLogger**: Vehicle maintenance tracker

### Application Tools
- **deploy-app.sh**: One-command app deployment
- **create-app.sh**: Generate application templates
- **manage-app-secrets.sh**: Secure credential management
- **check-resources.sh**: Monitor resource usage

## 🛠️ Management Commands

### Deploy Applications
```bash
# Deploy specific application
helmfile -l name=nextcloud apply

# Deploy all applications
helmfile apply

# Deploy only infrastructure
helmfile -l priority=-100,-90,-80 apply
```

### Manage Applications
```bash
# Check application status
kubectl get pods -n apps

# View application logs
kubectl logs -l app.kubernetes.io/name=nextcloud -n apps -f

# Scale application
kubectl scale deployment nextcloud --replicas=2 -n apps

# Remove application
helmfile -l name=nextcloud destroy
```

### Resource Monitoring
```bash
# Check resource usage
./check-resources.sh

# Monitor in real-time
kubectl top pods -A
kubectl top nodes
```

## 📊 Resource Planning

### Always-Free Tier Limits
- **CPU**: 4 vCPU total (ARM Ampere A1)
- **Memory**: 24GB total
- **Storage**: 200GB total

### Application Resource Allocation
```bash
# Small apps (web services)
resources:
  requests: { cpu: 200m, memory: 256Mi }
  limits: { cpu: 500m, memory: 512Mi }

# Medium apps (databases, media)
resources:
  requests: { cpu: 500m, memory: 512Mi }  
  limits: { cpu: 1000m, memory: 2Gi }

# Large apps (game servers, development)
resources:
  requests: { cpu: 1000m, memory: 2Gi }
  limits: { cpu: 3000m, memory: 4Gi }
```

## 🔐 Secret Management

### Create Application Secrets
```bash
# Create secure credentials for app
./manage-app-secrets.sh myapp create

# View existing secrets
kubectl get secrets -n apps

# Rotate passwords
./manage-app-secrets.sh myapp update
```

### Manual Secret Creation
```bash
kubectl create secret generic myapp-secrets \
  --from-literal=admin-password="$(openssl rand -base64 32)" \
  --from-literal=database-password="$(openssl rand -base64 32)" \
  --namespace=apps
```

## 🌐 Domain Configuration

### Add to Cloudflare Tunnel
```bash
# SSH to control plane
ssh ubuntu@oracle-k3s-control-plane.your-tailnet.ts.net

# Edit tunnel configuration
sudo nano /etc/cloudflared/config.yml

# Add your application:
# - hostname: "myapp.yourdomain.com"
#   service: http://localhost:30080

# Restart tunnel
sudo systemctl restart cloudflared

# Test access
curl -I https://myapp.yourdomain.com
```

## 📁 Directory Structure

```
helm-charts/
├── helmfile.yaml              # Main deployment orchestration
├── deploy.sh                  # Deploy all applications
├── deploy-app.sh              # Deploy single application
├── create-app.sh              # Generate app templates
├── manage-app-secrets.sh      # Secret management
├── check-resources.sh         # Resource monitoring
├── values/                    # Configuration files
│   ├── apps/                  # Application configurations
│   ├── infrastructure/        # Infrastructure components
│   └── monitoring/            # Monitoring stack
└── charts/                    # Custom Helm charts
```

## 🔧 Custom Application Creation

### Create New Application
```bash
# Generate application template
./create-app.sh myapp nginx:latest 80 myapp.yourdomain.com

# Or manually create structure
mkdir -p myapp/{templates,values}
```

### Application Template
```yaml
# myapp/values.yaml
hull:
  objects:
    deployment:
      myapp:
        pod:
          containers:
            myapp:
              image:
                repository: "nginx"
                tag: "latest"
              ports:
                http:
                  containerPort: 80
              env:
                - name: ADMIN_PASSWORD
                  valueFrom:
                    secretKeyRef:
                      name: myapp-secrets
                      key: admin-password
              resources:
                limits: { cpu: 500m, memory: 512Mi }
                requests: { cpu: 200m, memory: 256Mi }

    service:
      myapp:
        ports:
          http: { port: 80, targetPort: http }

    ingress:
      myapp:
        hosts:
          - host: myapp.yourdomain.com
            paths:
              - path: /
                pathType: Prefix
```

## 🛠️ Troubleshooting

### Common Issues

**Pod not starting**:
```bash
kubectl describe pod -l app.kubernetes.io/name=myapp -n apps
kubectl logs -l app.kubernetes.io/name=myapp -n apps
```

**Domain not accessible**:
```bash
# Check tunnel status
sudo cloudflared tunnel info k3s-cluster
nslookup myapp.yourdomain.com
```

**Resource constraints**:
```bash
./check-resources.sh
kubectl top pods -A
```

**Storage issues**:
```bash
kubectl get pvc -A
kubectl describe pvc myapp-data -n apps
```

## 🎯 Popular Applications

### Development
- **Gitea**: Git repository with web interface
- **GitLab CE**: Complete DevOps platform
- **Jenkins**: CI/CD automation

### Media & Content
- **Nextcloud**: File storage and collaboration
- **Jellyfin**: Media streaming server
- **PhotoPrism**: Photo management with AI

### Productivity
- **Vaultwarden**: Password manager
- **Wiki.js**: Documentation platform
- **Invoice Ninja**: Invoicing and accounting

### Gaming
- **Minecraft**: Game server with web management
- **Terraria**: 2D adventure game server

## 📊 Monitoring

Access monitoring at `https://grafana.yourdomain.com`:
- Resource usage dashboards
- Application performance metrics
- Infrastructure health monitoring
- Custom application dashboards

---

**🚀 Your applications are now running on enterprise infrastructure for $0!**
