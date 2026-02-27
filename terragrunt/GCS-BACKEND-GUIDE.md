# GCS Remote State Backend - Complete Setup

## Current Status

✅ **root.hcl configured** - Uses GCS backend  
✅ **Centralized .env created** - All credentials in one place  
✅ **Auto-bucket creation** - Terragrunt creates bucket automatically  
❌ **GCP credentials needed** - Follow setup below  

## Quick Setup (10 minutes)

### Step 1: Create GCP Project

1. Go to https://console.cloud.google.com
2. Create new project: `terraform-state`
3. **Enable billing** (required even for free tier)
4. Note your **Project ID** (e.g., `terraform-state-123456`)

### Step 2: Create Service Account

```bash
# Via gcloud CLI (if installed)
gcloud auth login
gcloud config set project YOUR_PROJECT_ID

# Create service account
gcloud iam service-accounts create terragrunt-state \
    --display-name="Terragrunt State Management"

# Grant Storage Admin role
gcloud projects add-iam-policy-binding YOUR_PROJECT_ID \
    --member="serviceAccount:terragrunt-state@YOUR_PROJECT_ID.iam.gserviceaccount.com" \
    --role="roles/storage.admin"

# Create and download key
gcloud iam service-accounts keys create ~/.gcp/terraform-state-key.json \
    --iam-account=terragrunt-state@YOUR_PROJECT_ID.iam.gserviceaccount.com

chmod 600 ~/.gcp/terraform-state-key.json
```

### Step 3: Or Via Console (No gcloud needed)

1. **IAM & Admin** → **Service Accounts** → **Create Service Account**
   - Name: `terragrunt-state`
   - Role: **Storage Admin**
2. **Keys** tab → **Add Key** → **Create new key** → **JSON**
3. Save as `~/.gcp/terraform-state-key.json`

### Step 4: Update .env

```bash
cd ~/Documents/git/always-free-cloud/terragrunt
nano .env
```

Update these lines:
```bash
export GCP_PROJECT_ID="terraform-state-123456"  # Your actual project ID
export GOOGLE_APPLICATION_CREDENTIALS="$HOME/.gcp/terraform-state-key.json"
export GCS_BUCKET_NAME="always-free-tfstate-$(whoami)"  # Keep this line
```

### Step 5: Test It!

```bash
cd ~/Documents/git/always-free-cloud/terragrunt/oci/compute_base

# Source credentials
source ../../.env

# Initialize - Terragrunt will create the bucket!
terragrunt init

# Expected output:
# Successfully configured the backend "gcs"!
# Bucket "always-free-tfstate-kyle" created in us-central1
```

## What Happens

1. **Terragrunt reads GCS_BUCKET_NAME from .env**
2. **Checks if bucket exists in GCP project**
3. **If not, creates it automatically** ✨
4. **Configures backend** to use the bucket
5. **State is now stored in GCS!**

## File Structure

```
terragrunt/
├── .env                    ← ALL credentials (OCI + GCP)
├── .env.example            ← Template for credentials
├── root.hcl                ← GCS backend config
└── oci/
    ├── compute_base/
    │   └── terragrunt.hcl  ← Sources ../../.env
    ├── minecraft_server/
    │   └── terragrunt.hcl  ← Sources ../../.env
    └── k3s/
        └── terragrunt.hcl  ← Sources ../../.env
```

## Verification

```bash
# Check if bucket was created
gcloud storage buckets list

# Should see:
# gs://always-free-tfstate-kyle/

# List state files
gcloud storage ls gs://always-free-tfstate-kyle/

# Should see your state files after deployment
```

## Benefits of GCS Backend

### vs Local State
✅ **Cloud backup** - State is safe in GCS  
✅ **Team collaboration** - Multiple people can use same state  
✅ **State locking** - Prevents concurrent modifications  

### vs OCI S3-Compatible
✅ **No STS validation** - No AWS credential issues!  
✅ **Native support** - Terragrunt/OpenTofu understand GCS natively  
✅ **Auto-creation** - Bucket created automatically  
✅ **Actually free** - No hidden costs or expiration  

### Cost (Always Free)
- **Storage**: 5 GB (your state is <1MB) ✅
- **Class A ops**: 5,000/month (state writes) ✅
- **Class B ops**: 50,000/month (state reads) ✅
- **Egress**: 1 GB/month to North America ✅

**Total: $0.00/month** 🎉

## Troubleshooting

### "Permission Denied" Error
```bash
# Verify service account has Storage Admin role
gcloud projects get-iam-policy YOUR_PROJECT_ID \
  --flatten="bindings[].members" \
  --filter="bindings.members:terragrunt-state@*"
```

### "Project Not Found"
- Verify project ID is correct in .env
- Check: `gcloud projects list`

### "Billing Not Enabled"
- GCP requires billing even for free tier
- Go to: **Billing** → **Link a billing account**
- You won't be charged if staying in free tier

### "Bucket Already Exists"
- Bucket names are globally unique
- Change `GCS_BUCKET_NAME` in .env to something unique
- Try: `always-free-tfstate-$(whoami)-$(date +%s)`

## Migration from Local State

If you already have local state files:

```bash
cd terragrunt/oci/compute_base

# Backup local state
cp terraform.tfstate terraform.tfstate.backup

# Source .env with GCP credentials
source ../../.env

# Reinitialize with GCS backend (will migrate state)
terragrunt init -migrate-state

# Verify migration
terragrunt state list
```

## Complete Example

```bash
# 1. Setup GCP (one time)
# - Create project
# - Create service account
# - Download key to ~/.gcp/terraform-state-key.json

# 2. Update .env
cd ~/Documents/git/always-free-cloud/terragrunt
cp .env.example .env
nano .env  # Fill in GCP_PROJECT_ID

# 3. Deploy compute
cd oci/compute_base
source ../../.env
terragrunt init    # Creates bucket automatically!
terragrunt plan
terragrunt apply

# 4. Deploy workload
cd ../minecraft_server
source ../../.env
terragrunt init    # Uses same bucket, different prefix!
terragrunt plan
terragrunt apply

# State files are now in:
# gs://always-free-tfstate-kyle/oci/compute_base/default.tfstate
# gs://always-free-tfstate-kyle/oci/minecraft_server/default.tfstate
```

## Next Steps

1. **Follow Step 1-4 above** to set up GCP credentials
2. **Test**: `cd terragrunt/oci/compute_base && source ../../.env && terragrunt init`
3. **Deploy**: `terragrunt plan && terragrunt apply`

Your state is now safely backed up in Google Cloud Storage! 🎉

---

**Need help?** See `docs/GCP-SETUP.md` for detailed GCP setup instructions.
