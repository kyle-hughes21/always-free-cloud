# GCP Backend Setup - Complete Reference

This document describes the GCP setup for Terraform remote state storage in Google Cloud Storage (GCS).

## Current Configuration

**Project:** `homelab-482115`  
**Bucket:** `gs://always-free-tfstate`  
**Location:** `us-central1`  
**Service Account:** `terraform-state@homelab-482115.iam.gserviceaccount.com`  
**Key File:** `~/.config/gcp/terraform-state-homelab.json`

## Setup Summary

### 1. Project Configuration

```bash
# Select project
gcloud config set project homelab-482115

# Set quota project for ADC
gcloud auth application-default set-quota-project homelab-482115
```

### 2. Enable Required APIs

```bash
gcloud services enable \
  storage.googleapis.com \
  storage-api.googleapis.com \
  iam.googleapis.com \
  cloudresourcemanager.googleapis.com
```

### 3. Service Account Creation

```bash
# Create service account
gcloud iam service-accounts create terraform-state \
  --display-name="Terraform State Management" \
  --description="Service account for managing Terraform state in GCS"

# Grant Storage Admin role
gcloud projects add-iam-policy-binding homelab-482115 \
  --member="serviceAccount:terraform-state@homelab-482115.iam.gserviceaccount.com" \
  --role="roles/storage.admin"

# Create and download key
mkdir -p ~/.config/gcp
gcloud iam service-accounts keys create ~/.config/gcp/terraform-state-homelab.json \
  --iam-account=terraform-state@homelab-482115.iam.gserviceaccount.com

# Secure the key file
chmod 600 ~/.config/gcp/terraform-state-homelab.json
```

### 4. GCS Bucket Creation

```bash
# Create bucket
gsutil mb -p homelab-482115 -c STANDARD -l us-central1 gs://always-free-tfstate

# Enable versioning (important for state files!)
gsutil versioning set on gs://always-free-tfstate

# Enable uniform bucket-level access
gsutil uniformbucketlevelaccess set on gs://always-free-tfstate
```

## Environment Variables

The following environment variables are configured in `terragrunt/.env`:

```bash
export GCP_PROJECT_ID="homelab-482115"
export GOOGLE_APPLICATION_CREDENTIALS="$HOME/.config/gcp/terraform-state-homelab.json"
export GCS_BUCKET_NAME="always-free-tfstate"
```

## Terragrunt Configuration

The `terragrunt/root.hcl` file is configured to use GCS as the remote backend:

```hcl
remote_state {
  backend = "gcs"
  
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  
  config = {
    project  = get_env("GCP_PROJECT_ID", "homelab-482115")
    location = "us-central1"
    bucket   = get_env("GCS_BUCKET_NAME", "always-free-tfstate")
    prefix   = "${path_relative_to_include()}/terraform.tfstate"
    
    # Enable state locking
    enable_bucket_policy_only = true
  }
}
```

## Usage

### For User Account

```bash
# Authenticate with your user account
gcloud auth login
gcloud config set project homelab-482115

# Use gcloud credentials
export GOOGLE_APPLICATION_CREDENTIALS=""  # Use ADC
```

### For Service Account (CI/CD)

```bash
# Activate service account
gcloud auth activate-service-account \
  --key-file="$HOME/.config/gcp/terraform-state-homelab.json"

# Or set environment variable
export GOOGLE_APPLICATION_CREDENTIALS="$HOME/.config/gcp/terraform-state-homelab.json"
```

### Testing Terragrunt

```bash
# Navigate to any module
cd terragrunt/oci/compute_base

# Load environment variables
source ../../../terragrunt/.env

# Initialize - will use GCS backend
terragrunt init

# Check state location
terragrunt state list
```

## Verification

### Check Bucket Configuration

```bash
# View bucket details
gsutil ls -L -b gs://always-free-tfstate

# List contents
gsutil ls -r gs://always-free-tfstate/

# Check versioning
gsutil versioning get gs://always-free-tfstate
```

### Test Read/Write Access

```bash
# Write test file
echo "test" | gsutil cp - gs://always-free-tfstate/test.txt

# Read test file
gsutil cat gs://always-free-tfstate/test.txt

# Delete test file
gsutil rm gs://always-free-tfstate/test.txt
```

### Verify Service Account Permissions

```bash
# Check IAM policy
gcloud projects get-iam-policy homelab-482115 \
  --flatten="bindings[].members" \
  --filter="bindings.members:terraform-state@homelab-482115.iam.gserviceaccount.com"

# List service account keys
gcloud iam service-accounts keys list \
  --iam-account=terraform-state@homelab-482115.iam.gserviceaccount.com
```

## State File Organization

Terragrunt automatically organizes state files by path:

```
gs://always-free-tfstate/
├── oci/
│   ├── compute_base/
│   │   └── terraform.tfstate
│   ├── k3s/
│   │   └── terraform.tfstate
│   ├── charts/
│   │   └── terraform.tfstate
│   └── minecraft_server/
│       └── terraform.tfstate
└── gcp/
    └── ...
```

## Security Best Practices

### Key Management

- ✅ Key file stored in `~/.config/gcp/` (outside project directory)
- ✅ Permissions set to `600` (read/write owner only)
- ✅ Key file excluded from git (in `.gitignore`)
- ✅ Never commit key file to version control

### Service Account Permissions

- ✅ Minimal permissions (Storage Admin only)
- ✅ Dedicated service account (not using project owner)
- ✅ Regular key rotation recommended (every 90 days)

### Bucket Security

- ✅ Versioning enabled (recover from accidental deletions)
- ✅ Uniform bucket-level access (no object-level ACLs)
- ✅ Private bucket (no public access)
- ✅ Located in specific region (us-central1)

## Troubleshooting

### Authentication Errors

**Problem:** `invalid_grant: Invalid grant: account not found`

**Solution:**
```bash
# Re-authenticate
gcloud auth activate-service-account \
  --key-file="$HOME/.config/gcp/terraform-state-homelab.json"
```

### Permission Denied Errors

**Problem:** `403 Forbidden` when accessing bucket

**Solution:**
```bash
# Verify service account has permissions
gcloud projects get-iam-policy homelab-482115 \
  --flatten="bindings[].members" \
  --filter="bindings.members:terraform-state@"

# Re-grant permissions if needed
gcloud projects add-iam-policy-binding homelab-482115 \
  --member="serviceAccount:terraform-state@homelab-482115.iam.gserviceaccount.com" \
  --role="roles/storage.admin"
```

### Bucket Not Found

**Problem:** `bucket does not exist`

**Solution:**
```bash
# Verify bucket exists
gsutil ls gs://always-free-tfstate

# Recreate if needed
gsutil mb -p homelab-482115 -c STANDARD -l us-central1 gs://always-free-tfstate
gsutil versioning set on gs://always-free-tfstate
```

### Environment Variable Issues

**Problem:** Terragrunt can't find credentials

**Solution:**
```bash
# Verify environment variables
echo $GOOGLE_APPLICATION_CREDENTIALS
echo $GCP_PROJECT_ID

# Re-source .env
cd terragrunt
source .env

# Or set manually
export GOOGLE_APPLICATION_CREDENTIALS="$HOME/.config/gcp/terraform-state-homelab.json"
export GCP_PROJECT_ID="homelab-482115"
```

## Costs

### Free Tier Limits

Google Cloud Storage free tier (within free trial or always free):
- **5 GB** - Standard Storage (regional)
- **1 GB** - Network egress to Americas/Asia (per month)
- **5,000** - Class A operations per month
- **50,000** - Class B operations per month

### Expected Usage

For typical Terragrunt usage:
- **State files:** ~100 KB each (minimal cost)
- **Versioning:** Previous versions accumulate (monitor size)
- **Operations:** Mostly Class B reads (well within limits)

**Estimated monthly cost:** ~$0.00 (well within free tier)

## Maintenance

### Regular Tasks

1. **Monitor bucket size:**
   ```bash
   gsutil du -sh gs://always-free-tfstate
   ```

2. **Review old state versions:**
   ```bash
   gsutil ls -a gs://always-free-tfstate/**/*.tfstate
   ```

3. **Clean up old versions (optional):**
   ```bash
   # List all versions
   gsutil ls -a gs://always-free-tfstate/oci/compute_base/terraform.tfstate
   
   # Delete specific version
   gsutil rm gs://always-free-tfstate/path/to/state#generation
   ```

4. **Rotate service account keys (every 90 days):**
   ```bash
   # Create new key
   gcloud iam service-accounts keys create ~/.config/gcp/terraform-state-homelab-new.json \
     --iam-account=terraform-state@homelab-482115.iam.gserviceaccount.com
   
   # Update environment variable
   # Delete old key after verifying new one works
   ```

## Backup Strategy

State files are critical - multiple protection layers:

1. **GCS versioning** - Enabled (recover deleted/overwritten files)
2. **Terragrunt locking** - Prevents concurrent modifications
3. **Local backups** - Optional but recommended:
   ```bash
   # Backup entire state bucket
   gsutil -m rsync -r gs://always-free-tfstate ~/backups/terraform-state/
   ```

## Alternative: Local Backend

If you prefer local state (not recommended for production):

```hcl
# In root.hcl, comment out GCS backend
# Use local backend instead
remote_state {
  backend = "local"
  config = {
    path = "${get_parent_terragrunt_dir()}/.terraform-state/${path_relative_to_include()}/terraform.tfstate"
  }
}
```

## References

- [Google Cloud Storage Documentation](https://cloud.google.com/storage/docs)
- [Terraform GCS Backend](https://www.terraform.io/docs/language/settings/backends/gcs.html)
- [Terragrunt Remote State](https://terragrunt.gruntwork.io/docs/features/keep-your-remote-state-configuration-dry/)
- [GCP Service Accounts](https://cloud.google.com/iam/docs/service-accounts)

---

**Setup Date:** December 23, 2024  
**Last Updated:** December 23, 2024  
**Status:** ✅ Active and Configured