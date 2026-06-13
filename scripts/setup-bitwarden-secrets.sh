#!/usr/bin/env bash

# Interactive Bitwarden Secrets Setup for Always-Free Infrastructure
# This script guides users through creating all required secrets in Bitwarden

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${BLUE}🔐 Interactive Bitwarden Secrets Setup${NC}"
echo -e "${BLUE}======================================${NC}"
echo ""
echo "This script will guide you through setting up all required secrets in Bitwarden"
echo "for your always-free multi-cloud infrastructure with unified observability."
echo ""

# Check dependencies
check_dependencies() {
    local missing=()
    
    if ! command -v bw &> /dev/null; then
        missing+=("bitwarden-cli")
    fi
    
    if ! command -v jq &> /dev/null; then
        missing+=("jq")
    fi
    
    if ! command -v openssl &> /dev/null; then
        missing+=("openssl")
    fi
    
    if [ ${#missing[@]} -gt 0 ]; then
        echo -e "${RED}❌ Missing required tools: ${missing[*]}${NC}"
        echo ""
        echo "Install them with:"
        echo "  macOS: brew install bitwarden-cli jq openssl"
        echo "  Linux: sudo apt install jq openssl && snap install bw"
        exit 1
    fi
}

# Ensure user is logged in and vault is unlocked
setup_bitwarden() {
    echo -e "${YELLOW}🔑 Setting up Bitwarden access...${NC}"
    
    if ! bw status | grep -q '"authenticated"'; then
        echo "Please log in to Bitwarden:"
        echo -n "Email: "
        read -r email
        bw login "$email"
    fi
    
    if ! bw status | grep -q '"unlocked"'; then
        echo -e "${YELLOW}🔓 Unlocking vault...${NC}"
        export BW_SESSION=$(bw unlock --raw)
    fi
    
    echo -e "${GREEN}✅ Bitwarden ready${NC}"
    echo ""
}

# Function to prompt for input with validation
prompt_input() {
    local prompt="$1"
    local var_name="$2"
    local required="$3"
    local is_secret="$4"
    local default_value="$5"
    
    while true; do
        echo -n -e "${CYAN}$prompt${NC}"
        if [ -n "$default_value" ]; then
            echo -n " [$default_value]"
        fi
        echo -n ": "
        
        if [ "$is_secret" = "true" ]; then
            read -s value
            echo ""
        else
            read -r value
        fi
        
        # Use default if empty
        if [ -z "$value" ] && [ -n "$default_value" ]; then
            value="$default_value"
        fi
        
        if [ "$required" = "true" ] && [ -z "$value" ]; then
            echo -e "${RED}❌ This field is required${NC}"
            continue
        fi
        
        declare -g "$var_name=$value"
        break
    done
}

# Function to create a Bitwarden item
create_bitwarden_item() {
    local name="$1"
    local notes="$2"
    shift 2
    local fields=("$@")
    
    local json_fields=""
    for field in "${fields[@]}"; do
        if [ -n "$json_fields" ]; then
            json_fields+=","
        fi
        json_fields+="$field"
    done
    
    local item_json=$(cat <<EOF
{
  "type": 2,
  "name": "$name",
  "notes": "$notes",
  "secureNote": {
    "type": 0
  },
  "fields": [$json_fields]
}
EOF
)
    
    echo -e "${YELLOW}📝 Creating Bitwarden item: $name${NC}"
    echo "$item_json" | bw encode | bw create item
    echo -e "${GREEN}✅ Created successfully${NC}"
    echo ""
}

# Generate secure password
generate_password() {
    openssl rand -base64 32 | tr -d "=+/" | cut -c1-25
}

# Setup Oracle Cloud Infrastructure secrets
setup_oci_secrets() {
    echo -e "${BLUE}☁️  Oracle Cloud Infrastructure Setup${NC}"
    echo "================================================="
    echo ""
    echo "You'll need these from your Oracle Cloud account:"
    echo "1. Go to Identity & Security → Users → Your User → API Keys"
    echo "2. Click 'Add API Key' → Generate API Key Pair"
    echo "3. Download the private key and copy the configuration details"
    echo ""
    
    prompt_input "Tenancy OCID (ocid1.tenancy.oc1..)" "oci_tenancy" "true" "false"
    prompt_input "User OCID (ocid1.user.oc1..)" "oci_user" "true" "false"
    prompt_input "API Key Fingerprint (aa:bb:cc:..)" "oci_fingerprint" "true" "false"
    prompt_input "Compartment OCID" "oci_compartment" "true" "false" "$oci_tenancy"
    prompt_input "Region" "oci_region" "true" "false" "us-ashburn-1"
    prompt_input "Private Key Path" "oci_key_path" "true" "false" "~/.oci/oci_api_key.pem"
    
    echo ""
    echo -e "${YELLOW}📝 Creating Oracle Cloud Infrastructure item...${NC}"
    
    local fields=(
        '{"name": "OCI_TENANCY_OCID", "value": "'$oci_tenancy'", "type": 0}'
        '{"name": "OCI_USER_OCID", "value": "'$oci_user'", "type": 0}'
        '{"name": "OCI_FINGERPRINT", "value": "'$oci_fingerprint'", "type": 0}'
        '{"name": "OCI_COMPARTMENT_ID", "value": "'$oci_compartment'", "type": 0}'
        '{"name": "OCI_REGION", "value": "'$oci_region'", "type": 0}'
        '{"name": "OCI_PRIVATE_KEY_PATH", "value": "'$oci_key_path'", "type": 0}'
    )
    
    create_bitwarden_item "Oracle Cloud Infrastructure - Always Free" \
        "Oracle Cloud credentials for always-free infrastructure deployment" \
        "${fields[@]}"
    
    echo -e "${YELLOW}🔑 Important: Make sure to copy your downloaded private key to $oci_key_path${NC}"
    echo -e "${YELLOW}    and set secure permissions: chmod 600 $oci_key_path${NC}"
    echo ""
}

# Setup Google Cloud Platform secrets (optional)
setup_gcp_secrets() {
    echo -e "${BLUE}☁️  Google Cloud Platform Setup (Optional)${NC}"
    echo "=================================================="
    echo ""
    echo "GCP is used for the unified monitoring hub. Skip if you only want Oracle Cloud."
    echo ""
    
    prompt_input "Include GCP monitoring hub? (y/n)" "include_gcp" "true" "false" "y"
    
    if [[ "$include_gcp" =~ ^[Yy]$ ]]; then
        echo ""
        echo "You'll need:"
        echo "1. A GCP project ID"
        echo "2. Service account key (JSON file)"
        echo ""
        
        prompt_input "GCP Project ID" "gcp_project" "true" "false"
        prompt_input "GCP Region" "gcp_region" "true" "false" "us-central1"
        prompt_input "GCP Zone" "gcp_zone" "true" "false" "us-central1-a"
        prompt_input "Service Account Key Path" "gcp_creds_path" "true" "false" "~/.gcp/credentials.json"
        
        local fields=(
            '{"name": "GCP_PROJECT_ID", "value": "'$gcp_project'", "type": 0}'
            '{"name": "GCP_REGION", "value": "'$gcp_region'", "type": 0}'
            '{"name": "GCP_ZONE", "value": "'$gcp_zone'", "type": 0}'
            '{"name": "GOOGLE_APPLICATION_CREDENTIALS", "value": "'$gcp_creds_path'", "type": 0}'
        )
        
        create_bitwarden_item "Google Cloud Platform - Always Free" \
            "GCP credentials for always-free monitoring infrastructure" \
            "${fields[@]}"
        
        echo -e "${YELLOW}🔑 Important: Copy your service account JSON to $gcp_creds_path${NC}"
        echo ""
    else
        echo -e "${YELLOW}⏭️  Skipping GCP setup${NC}"
        echo ""
    fi
}

# Setup common infrastructure secrets
setup_common_secrets() {
    echo -e "${BLUE}🌐 Common Infrastructure Setup${NC}"
    echo "================================="
    echo ""
    
    # SSH Key
    if [ -f ~/.ssh/id_rsa.pub ]; then
        default_ssh_key=$(cat ~/.ssh/id_rsa.pub)
        echo -e "${GREEN}✅ Found SSH key at ~/.ssh/id_rsa.pub${NC}"
        prompt_input "Use this SSH key? (y/n)" "use_default_ssh" "true" "false" "y"
        if [[ "$use_default_ssh" =~ ^[Yy]$ ]]; then
            ssh_key="$default_ssh_key"
        else
            prompt_input "SSH Public Key" "ssh_key" "true" "false"
        fi
    else
        echo -e "${YELLOW}⚠️  No SSH key found at ~/.ssh/id_rsa.pub${NC}"
        echo "Generate one with: ssh-keygen -t rsa -b 4096"
        prompt_input "SSH Public Key (ssh-rsa AAAA...)" "ssh_key" "true" "false"
    fi
    
    # Tailscale
    echo ""
    echo "Get your Tailscale auth key from: https://login.tailscale.com/admin/settings/keys"
    prompt_input "Tailscale Auth Key (tskey-auth-...)" "tailscale_key" "true" "true"
    
    # Home IP
    echo ""
    echo -e "${YELLOW}🌍 Getting your public IP address...${NC}"
    current_ip=$(curl -s ifconfig.me 2>/dev/null || echo "")
    if [ -n "$current_ip" ]; then
        echo -e "${GREEN}✅ Detected IP: $current_ip${NC}"
        prompt_input "Use this IP for home access? (y/n)" "use_current_ip" "true" "false" "y"
        if [[ "$use_current_ip" =~ ^[Yy]$ ]]; then
            home_ip="$current_ip/32"
        else
            prompt_input "Home IP (x.x.x.x/32)" "home_ip" "true" "false"
        fi
    else
        prompt_input "Home IP (x.x.x.x/32)" "home_ip" "true" "false"
    fi
    
    # Domain
    echo ""
    prompt_input "Domain for Cloudflare Tunnel (yourdomain.com)" "domain" "true" "false"
    
    # Cloudflare API Token
    echo ""
    echo "Get your Cloudflare API token from: Cloudflare Dashboard → My Profile → API Tokens"
    echo "Create token with Zone:DNS:Edit and Zone:Zone:Read permissions"
    prompt_input "Cloudflare API Token" "cf_token" "true" "true"
    
    local fields=(
        '{"name": "SSH_PUBLIC_KEY", "value": "'$ssh_key'", "type": 0}'
        '{"name": "TAILSCALE_AUTH_KEY", "value": "'$tailscale_key'", "type": 1}'
        '{"name": "HOME_IP", "value": "'$home_ip'", "type": 0}'
        '{"name": "DOMAIN", "value": "'$domain'", "type": 0}'
        '{"name": "CLOUDFLARE_API_TOKEN", "value": "'$cf_token'", "type": 1}'
    )
    
    create_bitwarden_item "Infrastructure Common - Always Free" \
        "Common secrets for infrastructure deployment" \
        "${fields[@]}"
}

# Setup monitoring secrets
setup_monitoring_secrets() {
    echo -e "${BLUE}📊 Monitoring Services Setup${NC}"
    echo "============================="
    echo ""
    echo "Setting up passwords for monitoring services (auto-generated secure passwords)"
    echo ""
    
    # Generate secure passwords
    grafana_password=$(generate_password)
    grafana_secret=$(generate_password)
    prometheus_password=$(generate_password)
    uptime_password=$(generate_password)
    monitoring_auth_password=$(generate_password)
    
    # ACME email
    prompt_input "Email for SSL certificates" "acme_email" "true" "false" "admin@$domain"
    
    echo ""
    echo -e "${GREEN}Generated secure passwords for all monitoring services${NC}"
    
    local fields=(
        '{"name": "GRAFANA_ADMIN_PASSWORD", "value": "'$grafana_password'", "type": 1}'
        '{"name": "GRAFANA_SECRET_KEY", "value": "'$grafana_secret'", "type": 1}'
        '{"name": "ACME_EMAIL", "value": "'$acme_email'", "type": 0}'
        '{"name": "PROMETHEUS_ADMIN_PASSWORD", "value": "'$prometheus_password'", "type": 1}'
        '{"name": "UPTIME_KUMA_PASSWORD", "value": "'$uptime_password'", "type": 1}'
        '{"name": "MONITORING_BASIC_AUTH_PASSWORD", "value": "'$monitoring_auth_password'", "type": 1}'
    )
    
    create_bitwarden_item "Monitoring Services - Unified Observability" \
        "Credentials for unified monitoring hub and observability services" \
        "${fields[@]}"
}

# Setup Cloudflare tunnel automation
setup_tunnel_automation() {
    echo -e "${BLUE}🚇 Cloudflare Tunnel Automation Setup${NC}"
    echo "======================================"
    echo ""
    echo "This enables fully automated tunnel setup. You'll need:"
    echo "1. Your Cloudflare Zone ID"
    echo "2. Your Cloudflare Account ID"
    echo ""
    
    # Get Zone ID
    echo -e "${YELLOW}Getting Zone ID for $domain...${NC}"
    zone_id=$(curl -s -X GET "https://api.cloudflare.com/client/v4/zones" \
        -H "Authorization: Bearer $cf_token" \
        -H "Content-Type: application/json" | \
        jq -r ".result[] | select(.name==\"$domain\") | .id" 2>/dev/null || echo "")
    
    if [ -n "$zone_id" ] && [ "$zone_id" != "null" ]; then
        echo -e "${GREEN}✅ Auto-detected Zone ID: $zone_id${NC}"
    else
        echo -e "${YELLOW}⚠️  Could not auto-detect Zone ID${NC}"
        echo "Find it in Cloudflare Dashboard → Your Domain → Overview → Zone ID"
        prompt_input "Zone ID" "zone_id" "true" "false"
    fi
    
    # Get Account ID
    echo -e "${YELLOW}Getting Account ID...${NC}"
    account_id=$(curl -s -X GET "https://api.cloudflare.com/client/v4/accounts" \
        -H "Authorization: Bearer $cf_token" \
        -H "Content-Type: application/json" | \
        jq -r ".result[0].id" 2>/dev/null || echo "")
    
    if [ -n "$account_id" ] && [ "$account_id" != "null" ]; then
        echo -e "${GREEN}✅ Auto-detected Account ID: $account_id${NC}"
    else
        echo -e "${YELLOW}⚠️  Could not auto-detect Account ID${NC}"
        echo "Find it in Cloudflare Dashboard → Right sidebar → Account ID"
        prompt_input "Account ID" "account_id" "true" "false"
    fi
    
    # Tunnel names
    prompt_input "Oracle Cloud tunnel name" "oracle_tunnel" "true" "false" "k3s-cluster"
    prompt_input "GCP monitoring tunnel name" "gcp_tunnel" "true" "false" "monitoring-hub"
    
    local fields=(
        '{"name": "CLOUDFLARE_API_TOKEN", "value": "'$cf_token'", "type": 1}'
        '{"name": "CLOUDFLARE_ZONE_ID", "value": "'$zone_id'", "type": 0}'
        '{"name": "CLOUDFLARE_ACCOUNT_ID", "value": "'$account_id'", "type": 0}'
        '{"name": "ORACLE_TUNNEL_NAME", "value": "'$oracle_tunnel'", "type": 0}'
        '{"name": "GCP_TUNNEL_NAME", "value": "'$gcp_tunnel'", "type": 0}'
    )
    
    create_bitwarden_item "Cloudflare Tunnel Automation" \
        "Automated tunnel setup for both Oracle Cloud and GCP" \
        "${fields[@]}"
    
    echo -e "${GREEN}🎉 Tunnel automation configured!${NC}"
    echo "Your deployment will now be fully automated."
    echo ""
}

# Main setup flow
main() {
    echo "This setup will create the following Bitwarden items:"
    echo "1. Oracle Cloud Infrastructure - Always Free"
    echo "2. Google Cloud Platform - Always Free (optional)"
    echo "3. Infrastructure Common - Always Free"
    echo "4. Monitoring Services - Unified Observability"
    echo "5. Cloudflare Tunnel Automation"
    echo ""
    
    prompt_input "Continue with setup? (y/n)" "continue_setup" "true" "false" "y"
    if [[ ! "$continue_setup" =~ ^[Yy]$ ]]; then
        echo "Setup cancelled."
        exit 0
    fi
    
    echo ""
    check_dependencies
    setup_bitwarden
    
    setup_oci_secrets
    setup_gcp_secrets
    setup_common_secrets
    setup_monitoring_secrets
    setup_tunnel_automation
    
    echo -e "${GREEN}🎉 Bitwarden secrets setup complete!${NC}"
    echo ""
    echo -e "${BLUE}Next steps:${NC}"
    echo "1. Copy your Oracle Cloud private key to the specified path"
    if [[ "$include_gcp" =~ ^[Yy]$ ]]; then
        echo "2. Copy your GCP service account JSON to the specified path"
    fi
    echo "3. Run: source ./fetch-secrets.sh"
    echo "4. Run: ./deploy.sh"
    echo ""
    echo -e "${YELLOW}Your infrastructure credentials are now securely stored in Bitwarden!${NC}"
}

# Run main function
main "$@" 