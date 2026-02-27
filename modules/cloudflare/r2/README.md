# Cloudflare R2 Backup Module

Automated backup storage using Cloudflare R2's always-free tier.

## Free Tier Limits

- **10GB storage**
- **1,000,000 Class A operations/month** (PUT, POST, LIST)
- **10,000,000 Class B operations/month** (GET, HEAD)
- **No egress fees** (unlike S3!)
- **S3-compatible API**

## Quick Start

### Basic Backup Bucket

```hcl
module "r2_backups" {
  source = "./modules/cloudflare/r2"
  
  account_id  = var.cloudflare_account_id
  bucket_name = "homelab-backups"
  location    = "auto"
}
```

### Multi-Bucket Setup

```hcl
module "r2_storage" {
  source = "./modules/cloudflare/r2"
  
  account_id = var.cloudflare_account_id
  bucket_name = "homelab"
  
  enable_app_data_bucket = true
  enable_media_bucket    = true
  enable_logs_bucket     = true
}
```

## Using with rclone

Add to `~/.config/rclone/rclone.conf`:

```ini
[r2]
type = s3
provider = Cloudflare
access_key_id = YOUR_ACCESS_KEY
secret_access_key = YOUR_SECRET_KEY
endpoint = https://ACCOUNT_ID.r2.cloudflarestorage.com
acl = private
```

### Sync OCI to R2

```bash
# One-time sync
rclone sync oci:oci-backups r2:homelab-backups --progress

# Scheduled daily backup (crontab)
0 2 * * * rclone sync oci:oci-backups r2:homelab-backups
```

## Deployment

```bash
cd terragrunt/cloudflare/r2
terragrunt init
terragrunt apply
```

## Cost Breakdown

| Resource | Usage | Monthly Cost |
|----------|-------|--------------|
| Storage (10GB) | Free tier | $0 |
| Class A operations (1M) | Free tier | $0 |
| Class B operations (10M) | Free tier | $0 |
| Egress bandwidth | Unlimited | $0 |
| **Total** | | **$0** |

Compare to AWS S3:
- Storage: $0.23/month for 10GB
- Egress: $0.90/GB
- **Savings**: ~$5-10/month

## Variables

- `account_id` - Cloudflare account ID (required)
- `bucket_name` - Base name for buckets (default: "backups")
- `location` - Location hint (default: "auto")
- `enable_app_data_bucket` - Create app data bucket
- `enable_media_bucket` - Create media bucket
- `enable_logs_bucket` - Create logs bucket

## Outputs

- `backup_bucket_name` - Main backup bucket name
- `r2_endpoint` - R2 API endpoint
- `deployment_summary` - Complete deployment info

## Integration with OCI

```bash
#!/bin/bash
# Daily backup script

DATE=$(date +%Y%m%d)
BACKUP_FILE="/tmp/k3s-backup-$DATE.tar.gz"

# Create backup
tar czf $BACKUP_FILE /var/lib/rancher/k3s

# Upload to R2
rclone copy $BACKUP_FILE r2:homelab-backups/

# Cleanup local
rm $BACKUP_FILE
```

Add to crontab:
```
0 2 * * * /usr/local/bin/backup-to-r2.sh
```

## Best Practices

1. **Use rclone** - Reliable sync with retry logic
2. **Encrypt locally** - Client-side encryption before upload
3. **Monitor usage** - Stay within 10GB limit
4. **Organize buckets** - Separate backup types
5. **Test restores** - Regularly verify backups work

## Monitoring

```bash
# Check bucket size
rclone size r2:homelab-backups

# List files
rclone ls r2:homelab-backups

# Verify sync
rclone check oci:oci-backups r2:homelab-backups
```

For complete documentation, see:
- Main README: `/proposals/MULTI_CLOUD_STRATEGY.md`
- Cloudflare R2 docs: https://developers.cloudflare.com/r2/
