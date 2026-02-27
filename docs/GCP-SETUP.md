# Google Cloud Platform Setup for Remote State

Quick guide to set up GCP for Terraform state storage (Always Free tier).

## Step 1: Create GCP Project

1. Go to https://console.cloud.google.com
2. Click "Select a project" → "New Project"
3. Name: `terraform-state` (or your choice)
4. Click "Create"
5. **Copy the Project ID** (e.g., `terraform-state-123456`)

## Step 2: Enable Required API

```bash
# Or via Console: APIs & Services → Enable APIs
gcloud services enable storage.googleapis.com
```

## Step 3: Create Service Account

1. Go to: IAM & Admin → Service Accounts
2. Click "Create Service Account"
3. Name: `terragrunt-state`
4. Description: "Terragrunt remote state management"
5. Click "Create and Continue"
6. Grant roles:
   - **Storage Admin** (roles/storage.admin)
7. Click "Done"

## Step 4: Create & Download Key

1. Click on the service account you just created
2. Go to "Keys" tab
3. Click "Add Key" → "Create new key"
4. Choose "JSON"
5. Click "Create"
6. Save the downloaded file as `~/.gcp/terraform-state-key.json`

```bash
mkdir -p ~/.gcp
mv ~/Downloads/terraform-state-*.json ~/.gcp/terraform-state-key.json
chmod 600 ~/.gcp/terraform-state-key.json
```

## Step 5: Test Authentication

```bash
export GOOGLE_APPLICATION_CREDENTIALS="$HOME/.gcp/terraform-state-key.json"
gcloud auth activate-service-account --key-file="$GOOGLE_APPLICATION_CREDENTIALS"
gcloud projects list
```

Should show your project!

## What You Need for .env

```bash
export GCP_PROJECT_ID="terraform-state-123456"           # Your project ID
export GOOGLE_APPLICATION_CREDENTIALS="$HOME/.gcp/terraform-state-key.json"
export GCS_BUCKET_NAME="always-free-tfstate"            # Any unique name
export GCS_LOCATION="us-central1"                       # Always free eligible
```

## Always Free Resources

✅ **5 GB storage** - Your state files are <1MB  
✅ **5,000 Class A ops/month** - Plenty for state updates  
✅ **50,000 Class B ops/month** - Plenty for state reads  
✅ **1 GB egress** - More than enough

## Bucket Auto-Creation

Terragrunt will automatically create the bucket if it doesn't exist!

Just provide:
- `GCP_PROJECT_ID`
- `GOOGLE_APPLICATION_CREDENTIALS`
- `GCS_BUCKET_NAME`

No manual bucket creation needed. 🎉

## Troubleshooting

### "Permission Denied"
- Verify service account has "Storage Admin" role
- Check key file path is correct

### "Project Not Found"
- Verify project ID is correct
- Ensure billing is enabled (required even for free tier)

### "Billing Not Enabled"
- Go to: Billing → Link a billing account
- You won't be charged if staying in free tier limits

## Quick Setup (5 minutes)

```bash
# 1. Create project in console
# 2. Enable billing (required for free tier)
# 3. Create service account with Storage Admin role
# 4. Download JSON key
# 5. Add to .env:

cat >> terragrunt/.env << 'ENVEOF'
export GCP_PROJECT_ID="your-project-id"
export GOOGLE_APPLICATION_CREDENTIALS="$HOME/.gcp/terraform-state-key.json"
export GCS_BUCKET_NAME="your-unique-bucket-name"
ENVEOF
```

Done! Terragrunt will handle the rest.
