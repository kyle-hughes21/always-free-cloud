#!/usr/bin/env bash

# Enhanced Bitwarden Secret Fetcher for Always-Free Infrastructure with Unified Observability
# This script retrieves secrets from Bitwarden and sets up environment variables
#
# FIRST TIME SETUP:
# If you haven't set up your secrets yet, run: ./setup-bitwarden-secrets.sh
# This will guide you through creating all required Bitwarden items interactively.

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}🔐 Fetching secrets from Bitwarden for unified observability infrastructure...${NC}"

# Check if Bitwarden CLI is installed
if ! command -v bw &> /dev/null; then
    echo -e "${RED}❌ Bitwarden CLI not found. Please install it first.${NC}"
    echo ""
    echo "Install with:"
    echo "  macOS: brew install bitwarden-cli"
    echo "  Linux: snap install bw"
    echo ""
    echo "Then run: ./setup-bitwarden-secrets.sh"
    exit 1
fi

# Check if jq is installed (needed for JSON parsing)
if ! command -v jq &> /dev/null; then
    echo -e "${RED}❌ jq not found. Please install it first.${NC}"
    echo "macOS: brew install jq"
    echo "Linux: sudo apt install jq"
    exit 1
fi

# Check if user is logged in
if ! bw status | grep -q '"authenticated"'; then
    echo -e "${RED}❌ Not logged in to Bitwarden.${NC}"
    echo ""
    echo "First time setup? Run: ./setup-bitwarden-secrets.sh"
    echo "Already have secrets? Login with: bw login your-email@example.com"
    exit 1
fi

# Check if vault is unlocked
if ! bw status | grep -q '"unlocked"'; then
    echo -e "${YELLOW}🔓 Vault is locked. Unlocking...${NC}"
    echo "Please enter your master password:"
    export BW_SESSION=$(bw unlock --raw)
fi

# Function to validate unified observability setup
validate_observability_setup() {
    echo -e "${YELLOW}🔍 Validating unified observability configuration...${NC}"
    
    local missing_components=()
    
    # Check Oracle Cloud credentials (required for primary infrastructure)
    if [ -z "$OCI_TENANCY_OCID" ]; then
        missing_components+=("Oracle Cloud credentials (primary infrastructure)")
    fi
    
    # Check GCP credentials (required for monitoring hub)
    if [ -z "$GCP_PROJECT_ID" ]; then
        missing_components+=("Google Cloud credentials (monitoring hub)")
    fi
    
    # Check monitoring credentials
    if [ -z "$GRAFANA_ADMIN_PASSWORD" ]; then
        missing_components+=("Monitoring service credentials (Grafana/Prometheus)")
    fi
    
    # Check Tailscale (required for cross-cloud networking)
    if [ -z "$TAILSCALE_AUTH_KEY" ]; then
        missing_components+=("Tailscale auth key (cross-cloud networking)")
    fi
    
    # Check domain configuration (required for professional URLs)
    if [ -z "$DOMAIN" ]; then
        missing_components+=("Domain configuration (professional URLs)")
    fi
    
    if [ ${#missing_components[@]} -gt 0 ]; then
        echo -e "${YELLOW}⚠️  Missing components for full unified observability:${NC}"
        for component in "${missing_components[@]}"; do
            echo "   • $component"
        done
        echo ""
        echo -e "${YELLOW}ℹ️  You can still deploy partial infrastructure, but full monitoring requires all components.${NC}"
        echo -e "${YELLOW}ℹ️  See SECRETS_MANAGEMENT.md for setup instructions.${NC}"
        echo ""
    else
        echo -e "${GREEN}✅ Full unified observability configuration detected!${NC}"
        echo -e "${GREEN}✅ Ready for complete multi-cloud deployment with monitoring${NC}"
        echo ""
    fi
}

# Function to get item ID by name
get_item_id() {
    local item_name="$1"
    bw list items --search "$item_name" | jq -r '.[0].id // empty'
}

# Function to get field value from item
get_field_value() {
    local item_id="$1"
    local field_name="$2"
    bw get item "$item_id" | jq -r ".fields[] | select(.name == \"$field_name\") | .value // empty"
}

# Function to download attachment
download_attachment() {
    local item_id="$1"
    local attachment_name="$2"
    local output_path="$3"
    
    mkdir -p "$(dirname "$output_path")"
    bw get attachment "$attachment_name" --itemid "$item_id" --output "$output_path"
    chmod 600 "$output_path"
}

# Get Oracle Cloud secrets
echo -e "${YELLOW}📋 Retrieving Oracle Cloud secrets...${NC}"
OCI_ITEM_ID=$(get_item_id "Oracle Cloud Infrastructure - Always Free")

if [ -n "$OCI_ITEM_ID" ]; then
    export OCI_TENANCY_OCID=$(get_field_value "$OCI_ITEM_ID" "OCI_TENANCY_OCID")
    export OCI_USER_OCID=$(get_field_value "$OCI_ITEM_ID" "OCI_USER_OCID")
    export OCI_FINGERPRINT=$(get_field_value "$OCI_ITEM_ID" "OCI_FINGERPRINT")
    export OCI_COMPARTMENT_ID=$(get_field_value "$OCI_ITEM_ID" "OCI_COMPARTMENT_ID")
    export OCI_REGION=$(get_field_value "$OCI_ITEM_ID" "OCI_REGION")
    export OCI_PRIVATE_KEY_PATH=$(get_field_value "$OCI_ITEM_ID" "OCI_PRIVATE_KEY_PATH")
    
    # Download private key if it exists as attachment
    if bw get item "$OCI_ITEM_ID" | jq -e '.attachments[]' > /dev/null 2>&1; then
        echo -e "${YELLOW}🔑 Downloading OCI private key...${NC}"
        download_attachment "$OCI_ITEM_ID" "oci_api_key.pem" "$HOME/.oci/oci_api_key.pem"
    fi
    
    echo -e "${GREEN}✓ Oracle Cloud secrets retrieved${NC}"
else
    echo -e "${RED}❌ Oracle Cloud secrets not found in Bitwarden${NC}"
    echo ""
    echo -e "${YELLOW}💡 Run the interactive setup to create all required secrets:${NC}"
    echo "   ./setup-bitwarden-secrets.sh"
    echo ""
    echo "Or manually create a Bitwarden item named:"
    echo "   'Oracle Cloud Infrastructure - Always Free'"
    echo "With fields: OCI_TENANCY_OCID, OCI_USER_OCID, OCI_FINGERPRINT, etc."
    echo ""
    exit 1
fi

# Get Google Cloud secrets (for monitoring hub)
echo -e "${YELLOW}📋 Retrieving Google Cloud secrets (monitoring hub)...${NC}"
GCP_ITEM_ID=$(get_item_id "Google Cloud Platform - Always Free")

if [ -n "$GCP_ITEM_ID" ]; then
    export GCP_PROJECT_ID=$(get_field_value "$GCP_ITEM_ID" "GCP_PROJECT_ID")
    export GCP_REGION=$(get_field_value "$GCP_ITEM_ID" "GCP_REGION")
    export GCP_ZONE=$(get_field_value "$GCP_ITEM_ID" "GCP_ZONE")
    export GOOGLE_APPLICATION_CREDENTIALS=$(get_field_value "$GCP_ITEM_ID" "GOOGLE_APPLICATION_CREDENTIALS")
    
    # Download service account key if it exists as attachment
    if bw get item "$GCP_ITEM_ID" | jq -e '.attachments[]' > /dev/null 2>&1; then
        echo -e "${YELLOW}🔑 Downloading GCP service account key...${NC}"
        download_attachment "$GCP_ITEM_ID" "credentials.json" "$HOME/.gcp/credentials.json"
    fi
    
    echo -e "${GREEN}✓ Google Cloud secrets retrieved${NC}"
else
    echo -e "${YELLOW}⚠️  Google Cloud secrets not found in Bitwarden${NC}"
    echo "Monitoring will be limited to Oracle Cloud self-monitoring."
fi

# Get common infrastructure secrets
echo -e "${YELLOW}📋 Retrieving common infrastructure secrets...${NC}"
COMMON_ITEM_ID=$(get_item_id "Infrastructure Common - Always Free")

if [ -n "$COMMON_ITEM_ID" ]; then
    export SSH_PUBLIC_KEY=$(get_field_value "$COMMON_ITEM_ID" "SSH_PUBLIC_KEY")
    export TAILSCALE_AUTH_KEY=$(get_field_value "$COMMON_ITEM_ID" "TAILSCALE_AUTH_KEY")
    export HOME_IP=$(get_field_value "$COMMON_ITEM_ID" "HOME_IP")
    export CLOUDFLARE_API_TOKEN=$(get_field_value "$COMMON_ITEM_ID" "CLOUDFLARE_API_TOKEN")
    export DOMAIN=$(get_field_value "$COMMON_ITEM_ID" "DOMAIN")
    
    echo -e "${GREEN}✓ Common infrastructure secrets retrieved${NC}"
else
    echo -e "${RED}❌ Common secrets not found in Bitwarden${NC}"
    echo ""
    echo -e "${YELLOW}💡 Run the interactive setup to create all required secrets:${NC}"
    echo "   ./setup-bitwarden-secrets.sh"
    echo ""
    echo "This will set up SSH keys, Tailscale, domain, and Cloudflare tokens."
    echo ""
    exit 1
fi

# Get monitoring and observability secrets
echo -e "${YELLOW}📋 Retrieving monitoring and observability secrets...${NC}"
MONITORING_ITEM_ID=$(get_item_id "Monitoring Services - Unified Observability")

if [ -n "$MONITORING_ITEM_ID" ]; then
    export GRAFANA_ADMIN_PASSWORD=$(get_field_value "$MONITORING_ITEM_ID" "GRAFANA_ADMIN_PASSWORD")
    export GRAFANA_SECRET_KEY=$(get_field_value "$MONITORING_ITEM_ID" "GRAFANA_SECRET_KEY")
    export ACME_EMAIL=$(get_field_value "$MONITORING_ITEM_ID" "ACME_EMAIL")
    export PROMETHEUS_ADMIN_PASSWORD=$(get_field_value "$MONITORING_ITEM_ID" "PROMETHEUS_ADMIN_PASSWORD")
    export UPTIME_KUMA_PASSWORD=$(get_field_value "$MONITORING_ITEM_ID" "UPTIME_KUMA_PASSWORD")
    export MONITORING_BASIC_AUTH_PASSWORD=$(get_field_value "$MONITORING_ITEM_ID" "MONITORING_BASIC_AUTH_PASSWORD")
    
    # Use Grafana password for Prometheus if not separately configured
    if [ -z "$PROMETHEUS_ADMIN_PASSWORD" ]; then
        export PROMETHEUS_ADMIN_PASSWORD="$GRAFANA_ADMIN_PASSWORD"
    fi
    if [ -z "$MONITORING_BASIC_AUTH_PASSWORD" ]; then
        export MONITORING_BASIC_AUTH_PASSWORD="$GRAFANA_ADMIN_PASSWORD"
    fi
    
    echo -e "${GREEN}✓ Monitoring secrets retrieved${NC}"
else
    echo -e "${YELLOW}⚠️  Monitoring secrets not found in Bitwarden${NC}"
    echo "Consider creating 'Monitoring Services - Unified Observability' item for enhanced monitoring."
fi

# Get Cloudflare tunnel automation secrets
echo -e "${YELLOW}📋 Retrieving Cloudflare tunnel automation secrets...${NC}"
TUNNEL_ITEM_ID=$(get_item_id "Cloudflare Tunnel Automation")

if [ -n "$TUNNEL_ITEM_ID" ]; then
    export CLOUDFLARE_API_TOKEN=$(get_field_value "$TUNNEL_ITEM_ID" "CLOUDFLARE_API_TOKEN")
    export CLOUDFLARE_ZONE_ID=$(get_field_value "$TUNNEL_ITEM_ID" "CLOUDFLARE_ZONE_ID")
    export CLOUDFLARE_ACCOUNT_ID=$(get_field_value "$TUNNEL_ITEM_ID" "CLOUDFLARE_ACCOUNT_ID")
    export ORACLE_TUNNEL_NAME=$(get_field_value "$TUNNEL_ITEM_ID" "ORACLE_TUNNEL_NAME")
    export GCP_TUNNEL_NAME=$(get_field_value "$TUNNEL_ITEM_ID" "GCP_TUNNEL_NAME")
    
    echo -e "${GREEN}✓ Cloudflare tunnel automation secrets retrieved${NC}"
else
    echo -e "${YELLOW}⚠️  Cloudflare tunnel automation secrets not found in Bitwarden${NC}"
    echo "Tunnel setup will require manual configuration."
fi

# Export environment variables for OpenTofu
echo -e "${YELLOW}🔧 Setting up OpenTofu environment variables...${NC}"

# Oracle Cloud (old variable names for compatibility)
export TF_VAR_tenancy_ocid="$OCI_TENANCY_OCID"
export TF_VAR_user_ocid="$OCI_USER_OCID"
export TF_VAR_fingerprint="$OCI_FINGERPRINT"
export TF_VAR_private_key_path="$OCI_PRIVATE_KEY_PATH"
export TF_VAR_compartment_id="$OCI_COMPARTMENT_ID"
export TF_VAR_region="$OCI_REGION"

# Google Cloud (for monitoring hub)
export TF_VAR_gcp_project_id="$GCP_PROJECT_ID"
export TF_VAR_gcp_region="$GCP_REGION"
export TF_VAR_gcp_zone="$GCP_ZONE"

# Network and access
export TF_VAR_ssh_public_key="$SSH_PUBLIC_KEY"
export TF_VAR_tailscale_auth_key="$TAILSCALE_AUTH_KEY"
export TF_VAR_home_ip="$HOME_IP"
export TF_VAR_domain="$DOMAIN"
export TF_VAR_cloudflare_api_token="$CLOUDFLARE_API_TOKEN"

# Monitoring configuration (exported as environment variables for terragrunt)
export GRAFANA_ADMIN_PASSWORD="$GRAFANA_ADMIN_PASSWORD"
export GRAFANA_SECRET_KEY="$GRAFANA_SECRET_KEY"
export ACME_EMAIL="$ACME_EMAIL"
export PROMETHEUS_ADMIN_PASSWORD="$PROMETHEUS_ADMIN_PASSWORD"
export UPTIME_KUMA_PASSWORD="$UPTIME_KUMA_PASSWORD"
export MONITORING_BASIC_AUTH_PASSWORD="$MONITORING_BASIC_AUTH_PASSWORD"

# Cloudflare tunnel automation (exported as environment variables for terragrunt)
export CLOUDFLARE_ZONE_ID="$CLOUDFLARE_ZONE_ID"
export CLOUDFLARE_ACCOUNT_ID="$CLOUDFLARE_ACCOUNT_ID"
# TF_VAR_* duplicates so the charts terragrunt config can read them via get_env.
export TF_VAR_cloudflare_zone_id="$CLOUDFLARE_ZONE_ID"
export TF_VAR_cloudflare_account_id="$CLOUDFLARE_ACCOUNT_ID"
export ORACLE_TUNNEL_NAME="$ORACLE_TUNNEL_NAME"
export GCP_TUNNEL_NAME="$GCP_TUNNEL_NAME"

# Set availability domain (use first available if not specified)
if [ -z "$OCI_AVAILABILITY_DOMAIN" ]; then
    echo -e "${YELLOW}ℹ️  No availability domain specified, will use first available${NC}"
    export TF_VAR_availability_domain=""
else
    export TF_VAR_availability_domain="$OCI_AVAILABILITY_DOMAIN"
fi

# Validate SSH public key
if [ -z "$SSH_PUBLIC_KEY" ] && [ -f ~/.ssh/id_rsa.pub ]; then
    echo -e "${YELLOW}ℹ️  Using default SSH public key from ~/.ssh/id_rsa.pub${NC}"
    export TF_VAR_ssh_public_key="$(cat ~/.ssh/id_rsa.pub)"
fi

# Note about Oracle IPs for GCP monitoring
echo -e "${YELLOW}ℹ️  Oracle Cloud IPs for GCP monitoring will be retrieved from deployment outputs${NC}"
echo -e "${YELLOW}ℹ️  Deploy Oracle Cloud first, then GCP monitoring will automatically discover the IPs${NC}"

# Validate the unified observability setup
validate_observability_setup

echo -e "${GREEN}✅ All secrets loaded successfully!${NC}"
echo ""
echo -e "${BLUE}📋 Environment configuration:${NC}"
echo "  • OCI Tenancy: ${OCI_TENANCY_OCID:0:20}..."
echo "  • OCI Region: $OCI_REGION"
echo "  • GCP Project: $GCP_PROJECT_ID"
echo "  • SSH Key: ${TF_VAR_ssh_public_key:0:30}..."
echo "  • Tailscale: $(if [ -n "$TAILSCALE_AUTH_KEY" ]; then echo "✅ Configured"; else echo "❌ Missing"; fi)"
echo "  • Domain: $(if [ -n "$DOMAIN" ]; then echo "✅ $DOMAIN"; else echo "❌ Not set"; fi)"
echo "  • Cloudflare: $(if [ -n "$CLOUDFLARE_API_TOKEN" ]; then echo "✅ Configured"; else echo "❌ Missing"; fi)"
echo "  • Tunnel Automation: $(if [ -n "$CLOUDFLARE_ZONE_ID" ] && [ -n "$CLOUDFLARE_ACCOUNT_ID" ]; then echo "✅ Fully automated"; else echo "❌ Manual setup required"; fi)"
echo "  • Monitoring: $(if [ -n "$GRAFANA_ADMIN_PASSWORD" ]; then echo "✅ Unified observability configured"; else echo "❌ No monitoring credentials"; fi)"
echo ""
echo -e "${BLUE}🏗️  Architecture Components:${NC}"
echo "  • Oracle Cloud: k3s cluster + applications (zero public IPs)"
echo "  • Google Cloud: Unified monitoring hub (Prometheus, Grafana, Uptime Kuma)"
echo "  • Cloudflare Tunnel: Secure global access with professional URLs"
echo "  • Tailscale Mesh: Cross-cloud networking and monitoring"
echo ""
echo -e "${BLUE}🚀 Deployment Order:${NC}"
echo "1. Oracle Cloud (OCI): Deploy k3s cluster and applications first"
echo "2. Google Cloud (GCP): Deploy monitoring hub (will discover Oracle IPs automatically)"
echo "3. Cloudflare Tunnels: Configure secure access for both clouds"
echo ""
echo -e "${BLUE}💡 Next steps:${NC}"
echo "1. Run: ./deploy.sh (deploys both Oracle and GCP in correct order)"
echo "2. Oracle Apps: ssh ubuntu@oracle-k3s-control-plane.your-tailnet.ts.net"
echo "3. GCP Monitoring: ssh nixos@monitoring-hub.your-tailnet.ts.net"
echo "4. Access your infrastructure:"
echo "   • Apps: https://dashboard.$DOMAIN, https://code.$DOMAIN"
echo "   • Monitoring: https://grafana.$DOMAIN, https://uptime.$DOMAIN"

echo ""
echo -e "${BLUE}📊 Unified Observability Features:${NC}"
echo "  • Cross-cloud monitoring: GCP monitors Oracle k3s cluster via Tailscale"
echo "  • Zero public IP monitoring: All metrics collected securely via mesh network"
echo "  • Professional monitoring URLs: Same domain for apps and monitoring"
echo "  • Mobile monitoring: Access dashboards from anywhere via Tailscale or domain"
echo "  • Enterprise security: Zero-trust networking with encrypted tunnels"

echo ""
echo -e "${GREEN}🎯 Ready to deploy! Run: ./deploy.sh${NC}"
