# GCP Always-Free Tier Monitoring Setup

This directory contains the Terragrunt configuration for deploying a monitoring stack on Google Cloud Platform's always-free tier.

## Architecture Overview

### Cloud Resources Used
- **Compute**: 1 e2-micro instance (1 GB RAM, 0.25-2 vCPU shared)
- **Storage**: 30 GB standard persistent disk
- **Network**: 1 GB egress per month, 1 static IP
- **Region**: us-central1 (required for always-free tier)

### Services Deployed
- **Prometheus**: Metrics collection and alerting
- **Grafana**: Metrics visualization and dashboards
- **Uptime Kuma**: HTTP/HTTPS uptime monitoring
- **Node Exporter**: System metrics collection
- **Blackbox Exporter**: HTTP endpoint monitoring
- **Nginx**: Reverse proxy with HTTPS termination
- **Tailscale**: Secure VPN access

## Deployment

### Prerequisites
1. **GCP Account**: With billing enabled (always-free tier is still billable account)
2. **Environment Variables**: Configure the following:
   ```bash
   export GCP_PROJECT_ID="your-gcp-project-id"
   export GCP_REGION="us-central1"
   export GCP_ZONE="us-central1-a"
   export HOME_NETWORK_CIDR="192.168.1.0/24"  # Your home network
   export DOMAIN="yourdomain.com"
   export SSH_PUBLIC_KEY="ssh-rsa AAAAB3..."
   
   # Monitoring targets
   export ORACLE_NODE_IP="your-oracle-ip"
   export PI_NODE_IP="your-pi-ip"
   
   # Service secrets
   export GRAFANA_ADMIN_PASSWORD="your-strong-password"
   export GRAFANA_SECRET_KEY="your-secret-key"
   export ACME_EMAIL="admin@yourdomain.com"
   export TAILSCALE_AUTH_KEY="your-tailscale-key"
   ```

3. **Authentication**: 
   ```bash
   gcloud auth login
   gcloud auth application-default login
   ```

### Deploy Network Infrastructure
```bash
cd terragrunt/gcp/network
terragrunt plan
terragrunt apply
```

### Deploy Compute Instance
```bash
cd terragrunt/gcp/compute
terragrunt plan
terragrunt apply
```

## Resource Monitoring

### Always-Free Tier Limits
- **Memory**: 1 GB total (our stack uses ~580-770 MB)
- **Storage**: 30 GB total (our stack uses ~20-26 GB)
- **Network**: 1 GB egress/month (our stack uses ~610-1110 MB)
- **CPU**: 0.25-2 vCPU shared (burst capability when idle)

### Monitoring Your Usage
Access the monitoring dashboards:
- **Grafana**: `https://grafana-gcp.yourdomain.com`
- **Uptime Kuma**: `https://uptime-gcp.yourdomain.com`
- **Prometheus**: `http://INTERNAL_IP:9090` (via Tailscale)

### Key Metrics to Watch
1. **Memory Usage**: Should stay under 900 MB (90% of 1 GB)
2. **Disk Usage**: Should stay under 27 GB (90% of 30 GB)
3. **Network Egress**: Monitor monthly usage in GCP Console

## Optimization Features

### Memory Optimizations
- Prometheus: 10-day retention, compression enabled
- Grafana: SQLite backend, alerting disabled
- System: 1GB swap file, memory pressure tuning

### Storage Optimizations
- Separate 10GB boot disk + 20GB data disk
- Automatic log rotation and compression
- NixOS garbage collection

### Network Optimizations
- 60-second scrape intervals (vs 30s default)
- Gzip compression for all HTTP traffic
- Minimal external dependencies

## Troubleshooting

### High Memory Usage
```bash
# SSH to instance
ssh nixos@EXTERNAL_IP

# Check memory usage
htop
free -h

# Restart services if needed
sudo systemctl restart prometheus
sudo systemctl restart grafana
```

### High Disk Usage
```bash
# Clean up logs
sudo journalctl --vacuum-size=500M

# Remove old NixOS generations
sudo nix-collect-garbage -d

# Check disk usage
df -h
```

### High Network Usage
Check GCP Console > Compute Engine > VM instances > your-instance > Monitoring

If approaching 1GB/month:
1. Increase scrape intervals to 120s
2. Reduce monitoring frequency
3. Defer system updates

## Scaling Beyond Always-Free

If you outgrow the always-free tier:
1. **Oracle Cloud**: More generous always-free tier (4 ARM cores, 24GB RAM)
2. **GCP Paid**: Upgrade to larger instance types
3. **Hybrid**: Keep monitoring on GCP, move heavy workloads to Oracle

## Security Notes

- **Firewall**: Only SSH, HTTP/HTTPS, and Tailscale ports open
- **HTTPS**: Automatic Let's Encrypt certificates
- **SSH**: Key-based authentication only, no passwords
- **VPN**: Tailscale for secure internal access
- **Updates**: Manual NixOS updates to control network usage

## Backup Strategy

### Critical Data
- **Grafana Dashboards**: Export via web UI
- **Prometheus Config**: Stored in this repository
- **Alerting Rules**: Stored in this repository

### Automated Backups
Consider setting up automated exports of:
- Grafana dashboards and datasources
- Prometheus recording rules
- Uptime Kuma configuration

## Cost Monitoring

The always-free tier should cost $0/month, but monitor:
- Network egress over 1GB/month
- Storage over 30GB
- Any premium features accidentally enabled

Set up billing alerts in GCP Console for any unexpected charges.
