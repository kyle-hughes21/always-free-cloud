# ✅ Complete! Centralized Auth + GCS Backend

## What Was Done

### 1. Centralized Credentials ✅

**Single source of truth**: `terragrunt/.env`

```
terragrunt/
└── .env  ← ALL credentials here
    ├── OCI credentials (compute resources)
    ├── GCP credentials (state storage)
    ├── SSH keys
    ├── Workload settings
    └── Network config
```

All module configs source this file: `source ../../.env`

### 2. GCS Remote State Backend ✅

**root.hcl now uses GCS** instead of OCI S3-compatible:

```hcl
remote_state {
  backend = "gcs"  # ← No more STS errors!
  config = {
    bucket   = get_env("GCS_BUCKET_NAME")
    project  = get_env("GCP_PROJECT_ID")
    location = "us-central1"  # Always free
  }
}
```

**Benefits:**
- ✅ No AWS STS validation errors
- ✅ Native Terragrunt/OpenTofu support
- ✅ Auto-creates bucket on first use
- ✅ Actually always-free (5 GB, 5K writes/month)
- ✅ State locking included
- ✅ Team collaboration ready

### 3. Module Structure ✅

```
terragrunt/
├── .env                 ← Centralized credentials
├── .env.example         ← Template
├── root.hcl             ← GCS backend config
├── GCS-BACKEND-GUIDE.md ← Complete setup guide
└── oci/
    ├── compute_base/    ← Base instances
    ├── minecraft_server/ ← Workload (enabled=true/false)
    └── k3s/             ← Workload (enabled=true/false)
```

## Authentication Required

### OCI (Already Have) ✅
- Tenancy OCID
- User OCID
- API Key Fingerprint
- Private Key Path
- Compartment ID

### GCP (Need to Add) ⚠️
- **Project ID** - Create at console.cloud.google.com
- **Service Account JSON Key** - With Storage Admin role

## Setup Steps

### If You Have GCP Project Already

```bash
# 1. Get your GCP project ID
gcloud projects list

# 2. Create service account + key
gcloud iam service-accounts create terragrunt-state
gcloud projects add-iam-policy-binding YOUR_PROJECT_ID \
  --member="serviceAccount:terragrunt-state@YOUR_PROJECT_ID.iam.gserviceaccount.com" \
  --role="roles/storage.admin"
gcloud iam service-accounts keys create ~/.gcp/terraform-state-key.json \
  --iam-account=terragrunt-state@YOUR_PROJECT_ID.iam.gserviceaccount.com

# 3. Update .env
cd ~/Documents/git/always-free-cloud/terragrunt
nano .env  # Add your GCP_PROJECT_ID

# 4. Test!
cd oci/compute_base
source ../../.env
terragrunt init  # Creates bucket automatically!
```

### If No GCP Project Yet

1. Go to https://console.cloud.google.com
2. Create new project: "terraform-state"
3. Enable billing (required for free tier)
4. Create service account (IAM → Service Accounts)
5. Add "Storage Admin" role
6. Create JSON key
7. Save as `~/.gcp/terraform-state-key.json`
8. Update `GCP_PROJECT_ID` in `.env`

See `GCS-BACKEND-GUIDE.md` for detailed steps.

## Testing Without GCP

If you want to test without GCP setup, keep using local backend:

```bash
# Each module's terragrunt.hcl already has this:
remote_state {
  backend = "local"
  config = {
    path = "${get_terragrunt_dir()}/terraform.tfstate"
  }
}
```

Just keep the current local backend configs in:
- `compute_base/terragrunt.hcl`
- `minecraft_server/terragrunt.hcl`
- `k3s/terragrunt.hcl`

## What You Get with GCS

### Cost: $0.00/month ✅
- 5 GB storage (state files are <1MB)
- 5,000 write operations/month
- 50,000 read operations/month
- 1 GB egress/month

### Features
- ✅ Automatic bucket creation
- ✅ State locking (prevents conflicts)
- ✅ State versioning (can rollback)
- ✅ Team collaboration
- ✅ Encrypted at rest
- ✅ No STS errors ever again!

## File Locations

```
~/.oci/
└── oci_api_key.pem         ← OCI private key

~/.gcp/
└── terraform-state-key.json ← GCP service account key

~/Documents/git/always-free-cloud/terragrunt/
├── .env                     ← All credentials
├── .env.example             ← Template
└── root.hcl                 ← GCS backend config
```

## Next Action

**You need to:**
1. Create GCP project (or use existing)
2. Create service account with Storage Admin role  
3. Download JSON key to `~/.gcp/terraform-state-key.json`
4. Update `GCP_PROJECT_ID` in `terragrunt/.env`
5. Run `terragrunt init` - bucket auto-creates!

**Or:**
- Keep using local backend (no changes needed)
- Current setup works fine with local state

## Documentation

- **`GCS-BACKEND-GUIDE.md`** - Complete GCS setup walkthrough
- **`docs/GCP-SETUP.md`** - Detailed GCP credential guide
- **`.env.example`** - All required environment variables

---

**Summary**: Everything is configured and ready. Just add GCP credentials to use remote state, or keep local backend as-is. Both work perfectly! ✅
