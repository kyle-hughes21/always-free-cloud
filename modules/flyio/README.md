# Fly.io Always-Free Edge Module

Deploy geo-distributed edge nodes using Fly.io's always-free tier.

## Free Tier Limits

- **3 shared-cpu VMs** with 256MB RAM each
- **3GB persistent storage** total (1GB per VM recommended)
- **160GB bandwidth/month**
- **Unlimited IPv6** addresses (IPv4 costs $2/month per IP)

## Quick Start

### Basic Edge Cache

```hcl
module "flyio_edge" {
  source = "./modules/flyio"
  
  organization       = "your-org-slug"
  app_name          = "edge-cache"
  node_count        = 3
  regions           = ["iad", "ams", "syd"]  # US, EU, APAC
  
  docker_image      = "your-registry/nginx:latest"
  tailscale_auth_key = var.tailscale_auth_key
  primary_backend_url = "http://k3s.tailnet.ts.net"
  
  enable_persistent_storage = true
  volume_size_gb = 1
}
```

## Use Cases

### 1. Edge Caching Layer
Cache content close to users globally

### 2. API Gateway
Route and rate-limit API requests at the edge

### 3. CDN
Serve static and dynamic content with low latency

### 4. Read Replicas
Distribute database reads across regions

## Deployment

```bash
# Install flyctl
curl -L https://fly.io/install.sh | sh

# Login
flyctl auth login

# Deploy with Terraform
cd terragrunt/flyio
terragrunt init
terragrunt apply
```

## Architecture

```
Users → Fly.io Edge (US) ──┐
Users → Fly.io Edge (EU) ──┼── Tailscale ── OCI k3s
Users → Fly.io Edge (APAC) ┘
```

## Cost Breakdown

| Resource | Quantity | Monthly Cost |
|----------|----------|--------------|
| VMs (256MB) | 3 | $0 |
| Storage | 3GB | $0 |
| Bandwidth | 160GB | $0 |
| IPv6 | 3 addresses | $0 |
| **Total** | | **$0** |

## Variables

See `vars.tf` for complete list. Key variables:

- `organization` - Your Fly.io org slug (required)
- `node_count` - Number of nodes (1-3, default: 3)
- `regions` - Deployment regions (default: ["iad", "ams", "syd"])
- `docker_image` - Container image to deploy
- `tailscale_auth_key` - For mesh networking

## Outputs

- `app_names` - Application names
- `app_hostnames` - Public hostnames
- `ipv6_addresses` - IPv6 addresses
- `deployment_summary` - Complete deployment info

## Monitoring

```bash
# View logs
flyctl logs -a edge-cache-iad

# SSH into node
flyctl ssh console -a edge-cache-iad

# Check status
flyctl status -a edge-cache-iad
```

## Best Practices

1. **Use Tailscale** - Connect nodes securely to your backend
2. **IPv6 Only** - Avoid IPv4 costs ($2/month per IP)
3. **Monitor Bandwidth** - 160GB/month limit
4. **Volume Distribution** - 1GB per region for 3 nodes
5. **Health Checks** - Configure in your app

## Popular Regions

- **iad** - US East (Virginia)
- **lax** - US West (Los Angeles)
- **ams** - Europe (Amsterdam)
- **fra** - Europe (Frankfurt)
- **syd** - Asia-Pacific (Sydney)
- **sin** - Asia-Pacific (Singapore)

For complete documentation, see:
- Main README: `/proposals/MULTI_CLOUD_STRATEGY.md`
- Fly.io docs: https://fly.io/docs/
