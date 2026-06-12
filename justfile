# Always-Free Multi-Cloud Infrastructure
# https://github.com/yourusername/always-free-cloud

# Default recipe to display help
default:
    @just --list

# Display detailed help and usage information
help:
    @echo "🚀 Always-Free Multi-Cloud Infrastructure"
    @echo "=========================================="
    @echo ""
    @echo "Common Commands:"
    @echo "  just setup              - Initial setup (dependencies, secrets)"
    @echo "  just deploy             - Deploy all infrastructure"
    @echo "  just deploy-oci         - Deploy only OCI infrastructure"
    @echo "  just deploy-k3s         - Deploy K3s cluster"
    @echo "  just deploy-minecraft   - Deploy Minecraft server"
    @echo "  just deploy-charts      - Deploy Helm charts"
    @echo "  just plan               - Show planned changes"
    @echo "  just destroy            - Destroy all infrastructure"
    @echo ""
    @echo "Utilities:"
    @echo "  just validate           - Validate Terraform/Terragrunt setup"
    @echo "  just fetch-secrets      - Fetch secrets from Bitwarden"
    @echo "  just retry-compute      - Retry OCI compute deployment"
    @echo "  just clean              - Clean cache and temporary files"
    @echo ""
    @echo "For more information, see README.md"

# Check if required dependencies are installed
check-deps:
    #!/usr/bin/env bash
    set -e
    echo "🔍 Checking dependencies..."
    deps=("tofu" "terragrunt" "jq" "k3sup" "kubectl")
    missing=()
    for dep in "${deps[@]}"; do
        if ! command -v "$dep" &> /dev/null; then
            missing+=("$dep")
        fi
    done
    if [ ${#missing[@]} -gt 0 ]; then
        echo "❌ Missing: ${missing[*]}"
        echo "Install: brew install tofuenv tgenv jq kubernetes-cli && tofuenv install && tgenv install"
        echo "  k3sup:  curl -sLS https://get.k3sup.dev | sh"
        exit 1
    fi
    echo "✅ All dependencies found"

# Initial setup: install dependencies and configure secrets
setup: check-deps
    @echo "🔧 Running initial setup..."
    @./scripts/setup-pre-commit-hooks.sh
    @echo "⚠️  Next step: Configure secrets with 'just setup-secrets'"

# Setup secrets in Bitwarden (interactive)
setup-secrets:
    @echo "🔐 Setting up secrets in Bitwarden..."
    @./scripts/setup-bitwarden-secrets.sh

# Cloudflare tunnel + DNS are managed by Terraform inside the charts
# module — `just deploy-charts` provisions them. This recipe just
# confirms the required env vars are present in the current shell.
setup-cloudflare:
    #!/usr/bin/env bash
    set -e
    echo "🌐 Verifying Cloudflare env..."
    missing=()
    for v in CLOUDFLARE_API_TOKEN TF_VAR_cloudflare_account_id TF_VAR_cloudflare_zone_id; do
      if [ -z "${!v}" ]; then missing+=("$v"); fi
    done
    if [ ${#missing[@]} -gt 0 ]; then
      echo "❌ Missing: ${missing[*]}"
      echo "Run: just fetch-secrets"
      exit 1
    fi
    echo "✅ Cloudflare env ready. Tunnel will be created on next 'just deploy-charts'."

# Setup Grafana Cloud secrets
setup-grafana:
    @echo "📊 Setting up Grafana Cloud..."
    @./scripts/setup-grafana-cloud-secrets.sh

# Fetch secrets from Bitwarden to environment
fetch-secrets:
    @echo "🔑 Fetching secrets from Bitwarden..."
    @./scripts/fetch-secrets.sh

# Validate Terraform/Terragrunt configuration
validate:
    @echo "✅ Validating configuration..."
    @./scripts/validate-tofu-setup.sh

# Run security scan
security-scan:
    @echo "🔒 Running security scan..."
    @./scripts/security-scan.sh

# Deploy all infrastructure (full stack)
deploy: check-deps
    @echo "🚀 Deploying all infrastructure..."
    @./scripts/deploy.sh

# Deploy only OCI compute base
deploy-oci: check-deps fetch-secrets
    @echo "☁️  Deploying OCI infrastructure..."
    cd terragrunt/oci/compute_base && terragrunt apply

# Deploy K3s cluster (requires compute_base) — installs via k3sup
deploy-k3s: check-deps fetch-secrets
    @echo "☸️  Installing K3s via k3sup..."
    @./scripts/install-k3s.sh

# Deploy Minecraft server (requires compute_base)
deploy-minecraft: check-deps fetch-secrets
    @echo "🎮 Deploying Minecraft server..."
    cd terragrunt/oci/minecraft_server && terragrunt apply

# Deploy Helm charts (requires k3s)
deploy-charts: check-deps fetch-secrets
    @echo "📦 Deploying Helm charts..."
    cd terragrunt/oci/charts && terragrunt apply

# Show planned changes for all infrastructure
plan: check-deps fetch-secrets
    @echo "📋 Planning infrastructure changes..."
    cd terragrunt/oci && terragrunt run-all plan

# Show planned changes for specific module
plan-module module: check-deps fetch-secrets
    @echo "📋 Planning {{module}} changes..."
    cd terragrunt/oci/{{module}} && terragrunt plan

# Retry OCI compute deployment (handles capacity issues)
retry-compute: check-deps fetch-secrets
    @echo "🔄 Retrying OCI compute deployment..."
    @./scripts/retry-compute.sh

# Destroy all infrastructure (with confirmation)
destroy: check-deps fetch-secrets
    @echo "⚠️  WARNING: This will destroy ALL infrastructure!"
    @echo -n "Type 'yes' to confirm: " && read confirm && [ "$$confirm" = "yes" ] || (echo "Cancelled" && exit 1)
    @echo "💥 Destroying infrastructure..."
    cd terragrunt/oci && terragrunt run-all destroy

# Destroy specific module
destroy-module module: check-deps fetch-secrets
    @echo "⚠️  Destroying {{module}}..."
    @echo -n "Type 'yes' to confirm: " && read confirm && [ "$$confirm" = "yes" ] || (echo "Cancelled" && exit 1)
    cd terragrunt/oci/{{module}} && terragrunt destroy

# Clean Terragrunt cache and temporary files
clean:
    @echo "🧹 Cleaning cache and temporary files..."
    find . -type d -name ".terragrunt-cache" -exec rm -rf {} + 2>/dev/null || true
    find . -type d -name ".terraform" -exec rm -rf {} + 2>/dev/null || true
    @echo "✅ Cleanup complete"

# Show outputs from all deployed infrastructure
outputs:
    @echo "📊 Infrastructure outputs..."
    cd terragrunt/oci && terragrunt run-all output

# Show outputs from specific module
output-module module:
    @echo "📊 {{module}} outputs..."
    cd terragrunt/oci/{{module}} && terragrunt output

# SSH into OCI instance (requires instance name)
ssh instance="main":
    #!/usr/bin/env bash
    IP=$(cd terragrunt/oci/compute_base && terragrunt output -json | jq -r '.instance_public_ips.value[0]')
    if [ -z "$IP" ] || [ "$IP" = "null" ]; then
        echo "❌ No instance IP found. Has compute_base been deployed?"
        exit 1
    fi
    echo "🔗 Connecting to $IP..."
    ssh ubuntu@$IP

# Show deployment status
status:
    @echo "📊 Deployment Status"
    @echo "===================="
    @echo ""
    @echo "OCI Compute Base:"
    @cd terragrunt/oci/compute_base 2>/dev/null && terragrunt output -json 2>/dev/null | jq -r '.instance_public_ips.value[]? // "Not deployed"' || echo "Not deployed"
    @echo ""
    @echo "K3s Cluster:"
    @KUBECONFIG="${KUBECONFIG_PATH:-$HOME/.kube/oci-config}" kubectl get nodes 2>/dev/null || echo "❌ Not deployed (run: just deploy-k3s)"
    @echo ""
    @echo "Minecraft Server:"
    @cd terragrunt/oci/minecraft_server 2>/dev/null && echo "✅ Deployed" || echo "❌ Not deployed"
    @echo ""
    @echo "Helm Charts:"
    @cd terragrunt/oci/charts 2>/dev/null && echo "✅ Deployed" || echo "❌ Not deployed"

# Update Terragrunt and OpenTofu to latest versions
update-tools:
    @echo "⬆️  Updating tools..."
    tofuenv install latest
    tofuenv use latest
    tgenv install latest
    tgenv use latest
    @echo "✅ Tools updated"

# Format all Terraform files
fmt:
    @echo "🎨 Formatting Terraform files..."
    @find . -name "*.tf" -not -path "*/.terragrunt-cache/*" -not -path "*/.terraform/*" -exec tofu fmt {} \;
    @echo "✅ Formatting complete"

# Validate all Terraform modules
validate-modules:
    @echo "🔍 Validating Terraform modules..."
    @for dir in modules/oci/*/; do \
        echo "Validating $$dir..."; \
        cd "$$dir" && tofu init -backend=false && tofu validate && cd - > /dev/null; \
    done
    @echo "✅ All modules valid"

# Show free tier limits and current usage
limits:
    @echo "💰 OCI Free Tier Limits"
    @echo "======================="
    @echo "ARM CPUs:    4 OCPU (Ampere A1)"
    @echo "RAM:         24 GB total"
    @echo "Storage:     200 GB block volumes"
    @echo "Networking:  10 TB/month outbound"
    @echo "Load Balancer: 1 instance (10 Mbps)"
    @echo ""
    @echo "💡 Stay within these limits to remain free forever!"

# Quick deploy for development (compute + k3s)
dev-deploy: deploy-oci deploy-k3s
    @echo "🎉 Development environment deployed!"

# Quick deploy for gaming (compute + minecraft)
gaming-deploy: deploy-oci deploy-minecraft
    @echo "🎮 Gaming environment deployed!"

# Full application stack (compute + k3s + charts)
full-deploy: deploy-oci deploy-k3s deploy-charts
    @echo "🚀 Full application stack deployed!"

# Open project documentation in browser
docs:
    @echo "📚 Opening documentation..."
    @open README.md 2>/dev/null || xdg-open README.md 2>/dev/null || echo "See README.md"

# Show cost estimate (always $0!)
cost:
    @echo "💸 Cost Estimate"
    @echo "================"
    @echo "Monthly Cost:     $0.00"
    @echo "Annual Cost:      $0.00"
    @echo "Lifetime Cost:    $0.00"
    @echo ""
    @echo "✨ Always free, forever!"
    @echo ""
    @echo "Equivalent paid value: ~$75-100/month"
