# Pre-deploy dry-run plan

This is the smallest sequence of commands that exercises the deploy path
without creating any real OCI or Cloudflare resources. Run it before any
`terragrunt apply` to surface configuration errors while they're cheap
to fix.

## Prerequisites

- `tofu`, `terragrunt`, `jq`, `k3sup`, `kubectl`, `bw` (Bitwarden CLI),
  `gcloud` all on PATH (`just check-deps` covers most).
- Bitwarden vault with the items `setup-bitwarden-secrets.sh` creates.
- A GCP project for Terraform state (free tier — Terragrunt will
  auto-create the GCS bucket on first run). Application Default
  Credentials configured: `gcloud auth application-default login`.

## Sequence

```bash
# 1. Load secrets into the current shell. Sources from Bitwarden.
just fetch-secrets
source terragrunt/oci/minecraft_server/.env

# 2. Smoke-check that the Cloudflare and OCI envs are non-empty.
just setup-cloudflare    # validates CLOUDFLARE_API_TOKEN, account, zone
test -n "$TF_VAR_tenancy_ocid" && echo "OCI tenancy: ok"
test -n "$TF_VAR_compartment_id" && echo "OCI compartment: ok"
test -n "$GCP_PROJECT_ID" && echo "GCS state: ok"

# 3. Plan each unit in dependency order. tofu init will run automatically;
#    the GCS bucket is auto-created on the first init. terragrunt's
#    mock_outputs let dependencies plan before predecessors are applied.

cd terragrunt/oci/network
terragrunt plan
# Expected: ~10 resources (VCN, IGW, public/private subnets, route tables,
# security lists). No errors. Read the security_list output — public list
# opens 22/80/443 to 0.0.0.0/0; tighten before going live if you care.

cd ../compute_base
terragrunt plan
# Expected: 2 oci_core_instance resources, 1 NSG with SSH + egress + k3s
# rules (TCP 6443 from HOME_IP, intra-NSG all-protocol). With mock_outputs,
# vcn_id and subnet_id show as ocid1.*.mock — fine for plan.
# Watch for "no images found" errors → indicates the data source for
# Ubuntu 22.04 ARM image returned empty; would mean OCI auth is wrong
# or the region is misconfigured.

cd ../charts
terragrunt plan
# Expected: ~30+ resources covering CCM/CSI manifests, kubernetes_secrets
# for OCI auth, the CouchDB helm release, cloudflared deployment,
# cloudflare tunnel + DNS record. Mock dependency outputs let this plan
# without compute_base applied. The helm and kubernetes providers will
# try to reach the cluster — without one, they'll error. To plan-only:
# pre-create an empty kubeconfig at $KUBECONFIG_PATH or skip this step
# until k3s is up.
```

## What to fix before `apply`

- Any `Error:` from `terragrunt plan` is a stop. Fix and re-plan.
- `Warning: ... mock outputs ...` is expected before the predecessor is
  applied; ignore.
- If charts plan fails on missing kubeconfig, that's the chicken-and-egg
  noted above. The real flow is plan-network → apply-network →
  plan-compute → apply-compute → install-k3s → plan-charts → apply-charts.

## After dry-run looks good

```bash
cd terragrunt/oci/network && terragrunt apply
cd ../compute_base && terragrunt apply        # ← OCI capacity gauntlet
just deploy-k3s                               # k3sup install + worker joins
export KUBECONFIG=~/.kube/oci-config
cd terragrunt/oci/charts && terragrunt apply
```

Then per `modules/oci/charts/helm-charts/values/apps/couchdb.README.md`:
fetch the admin password, create the `obsidian-livesync` database,
configure the Obsidian Self-hosted LiveSync plugin on each device.
