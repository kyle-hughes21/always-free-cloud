#!/bin/bash

# Always-Free Multi-Cloud Infrastructure Deployment Script
# This script deploys infrastructure only to truly always-free providers

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🚀 Always-Free Multi-Cloud Infrastructure Deployment${NC}"
echo "=================================================================="

# Check if required tools are installed
check_dependencies() {
    echo -e "${YELLOW}Checking dependencies...${NC}"

    local deps=("tofu" "terragrunt")
    local missing=()

    for dep in "${deps[@]}"; do
        if ! command -v "$dep" &> /dev/null; then
            missing+=("$dep")
        fi
    done

    if [ ${#missing[@]} -gt 0 ]; then
        echo -e "${RED}Missing dependencies: ${missing[*]}${NC}"
        echo "Please install the missing tools:"
        echo "  macOS: brew install tofuenv tgenv && tofuenv install && tgenv install"
        echo "  Linux: See OPENTOFU_MIGRATION_GUIDE.md for installation instructions"
        exit 1
    fi

    echo -e "${GREEN}✓ All dependencies found${NC}"
}

# Load environment variables
load_env() {
    if [ -f ".env" ]; then
        echo -e "${YELLOW}Loading environment variables...${NC}"
        source .env
        echo -e "${GREEN}✓ Environment variables loaded${NC}"
    else
        echo -e "${YELLOW}⚠️  No .env file found. Using system environment variables.${NC}"
        echo "For easier setup, copy .env.example to .env and configure your credentials."
    fi
}

# Validate environment variables
validate_env() {
    echo -e "${YELLOW}Validating environment variables...${NC}"

    # Check for SSH key
    if [ -z "$SSH_PUBLIC_KEY" ]; then
        echo -e "${YELLOW}⚠️  SSH_PUBLIC_KEY not set. Using default SSH key if available.${NC}"
    fi

    # Check for home IP
    if [ -z "$HOME_IP" ]; then
        echo -e "${YELLOW}⚠️  HOME_IP not set. Using 0.0.0.0/0 (public access).${NC}"
        echo "For better security, set HOME_IP to your public IP address."
        export HOME_IP="0.0.0.0/0"
    fi

    echo -e "${GREEN}✓ Environment validation complete${NC}"
}

# Deploy Oracle Cloud Infrastructure
deploy_oci() {
    echo -e "${BLUE}Deploying Oracle Cloud Infrastructure...${NC}"

    # Check for OCI credentials using both old and new variable names
    local oci_tenancy="${OCI_TENANCY_OCID:-${TF_VAR_tenancy_ocid}}"
    local oci_user="${OCI_USER_OCID:-${TF_VAR_user_ocid}}"
    local oci_fingerprint="${OCI_FINGERPRINT:-${TF_VAR_fingerprint}}"
    local oci_key_path="${OCI_PRIVATE_KEY_PATH:-${TF_VAR_private_key_path}}"

    if [ -z "$oci_tenancy" ] || [ -z "$oci_user" ] || [ -z "$oci_fingerprint" ] || [ -z "$oci_key_path" ]; then
        echo -e "${YELLOW}⚠️  OCI credentials not found, skipping OCI deployment${NC}"
        echo "To deploy to Oracle Cloud, set these environment variables:"
        echo "  OCI_TENANCY_OCID, OCI_USER_OCID, OCI_FINGERPRINT, OCI_PRIVATE_KEY_PATH"
        return
    fi

    # Export the old variable names for compatibility with existing OpenTofu code
    export TF_VAR_tenancy_ocid="$oci_tenancy"
    export TF_VAR_user_ocid="$oci_user"
    export TF_VAR_fingerprint="$oci_fingerprint"
    export TF_VAR_private_key_path="$oci_key_path"
    export TF_VAR_compartment_id="${OCI_COMPARTMENT_ID:-$oci_tenancy}"
    export TF_VAR_region="${OCI_REGION:-us-ashburn-1}"

    if [ ! -d "../terragrunt/oci" ]; then
        echo -e "${YELLOW}⚠️  OCI terragrunt configuration not found, skipping OCI deployment${NC}"
        return
    fi

    cd ../terragrunt/oci

    echo "Deploying OCI network..."
    if [ -d "network" ]; then
        cd network && terragrunt apply -auto-approve && cd ..
    fi

    echo "Deploying OCI compute..."
    if [ -d "compute" ]; then
        cd compute && terragrunt apply -auto-approve && cd ..
    fi

    echo "Deploying OCI storage..."
    if [ -d "storage" ]; then
        cd storage && terragrunt apply -auto-approve && cd ..
    fi

    cd ../../..
    echo -e "${GREEN}✓ OCI deployment complete${NC}"
}

# Deploy Google Cloud Platform
deploy_gcp() {
    echo -e "${BLUE}Deploying Google Cloud Platform...${NC}"

    local gcp_project="${GCP_PROJECT_ID:-${TF_VAR_gcp_project_id}}"
    local gcp_creds="${GOOGLE_APPLICATION_CREDENTIALS}"

    if [ -z "$gcp_project" ]; then
        echo -e "${YELLOW}⚠️  GCP project ID not found, skipping GCP deployment${NC}"
        echo "To deploy to Google Cloud, set these environment variables:"
        echo "  GCP_PROJECT_ID, GOOGLE_APPLICATION_CREDENTIALS"
        return
    fi

    # Export for compatibility with existing OpenTofu code
    export TF_VAR_gcp_project_id="$gcp_project"
    export TF_VAR_gcp_region="${GCP_REGION:-us-central1}"
    export TF_VAR_gcp_zone="${GCP_ZONE:-us-central1-a}"

    if [ ! -d "../terragrunt/gcp" ]; then
        echo -e "${YELLOW}⚠️  GCP terragrunt configuration not found, skipping GCP deployment${NC}"
        return
    fi

    cd ../terragrunt/gcp/compute
    terragrunt apply -auto-approve
    cd ../../../..

    echo -e "${GREEN}✓ GCP deployment complete${NC}"
}

# Display deployment summary
show_summary() {
    echo -e "${BLUE}📊 Deployment Summary${NC}"
    echo "=================================================================="
    echo -e "${GREEN}✓ Always-free infrastructure deployed successfully!${NC}"
    echo ""

    # Show public IPs for direct access
    echo -e "${YELLOW}🌐 Public IP Addresses (for direct access):${NC}"

    local has_instances=false

    # Oracle Cloud
    if [ -d "../terragrunt/oci/compute" ]; then
        echo "Oracle Cloud Instances:"
        cd ../terragrunt/oci/compute

        # Get all instance IPs
        local oci_outputs=$(terragrunt output -json 2>/dev/null || echo "{}")
        if echo "$oci_outputs" | grep -q "public_ip"; then
            echo "$oci_outputs" | grep -oP '"public_ip":\s*"\K[^"]*' | while read ip; do
                echo "  - Instance: $ip (ssh ubuntu@$ip)"
            done
            has_instances=true
        fi

        cd ../../../..
    fi

    # GCP
    if [ -d "../terragrunt/gcp/compute" ]; then
        echo "Google Cloud Platform:"
        cd ../terragrunt/gcp/compute

        local gcp_ip=$(terragrunt output -raw external_ip 2>/dev/null || echo "")
        if [ -n "$gcp_ip" ] && [ "$gcp_ip" != "null" ]; then
            echo "  - gcp-micro: $gcp_ip (ssh ubuntu@$gcp_ip)"
            has_instances=true
        fi

        cd ../../../..
    fi

    if [ "$has_instances" = false ]; then
        echo "  No instances deployed. Check the deployment logs above for any issues."
    fi

    echo ""
    echo -e "${YELLOW}💰 Cost Information:${NC}"
    echo "• Oracle Cloud: $0/month forever (within always-free limits)"
    echo "• Google Cloud: $0/month forever (within always-free limits)"
    echo "• Combined value: ~$375/month if paid - yours for free!"
    echo ""

    echo -e "${YELLOW}🔐 Access Options:${NC}"
    echo "1. Direct SSH access: Use the public IPs above"
    echo "2. Tailscale VPN: Run 'tailscale up' to access via .ts.net domains"
    echo ""

    echo -e "${YELLOW}🛠️  What You Can Do Now:${NC}"
    echo "• Deploy web applications with Docker"
    echo "• Set up a k3s Kubernetes cluster (Oracle ARM instances)"
    echo "• Host databases, file storage, monitoring tools"
    echo "• Create development environments and CI/CD pipelines"
    echo "• Learn cloud technologies risk-free"
    echo ""

    echo -e "${YELLOW}📚 Next Steps:${NC}"
    echo "1. SSH into your instances and explore the pre-installed tools"
    echo "2. Check out the project ideas in the README.md"
    echo "3. Set up monitoring with Grafana and Prometheus"
    echo "4. Deploy your first containerized application"
    echo ""

    echo -e "${GREEN}🎉 Your free cloud infrastructure is ready to use!${NC}"
}

# Main deployment function
main() {
    echo "Starting always-free deployment at $(date)"

    check_dependencies
    load_env
    validate_env

    # Deploy to always-free providers only
    deploy_oci
    deploy_gcp

    # Check if tunnel automation is available
    if [ -n "$CLOUDFLARE_ZONE_ID" ] && [ -n "$CLOUDFLARE_ACCOUNT_ID" ] && [ -n "$CLOUDFLARE_API_TOKEN" ]; then
        echo -e "${BLUE}🌐 Cloudflare Tunnel automation detected${NC}"
        read -p "Would you like to automatically setup Cloudflare Tunnels? (y/n): " -r
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            echo -e "${YELLOW}🚀 Running automated tunnel setup...${NC}"
            ./scripts/setup-cloudflare-tunnels.sh

            if [ $? -eq 0 ]; then
                echo -e "${GREEN}✅ Tunnel setup completed successfully!${NC}"
                echo -e "${YELLOW}⏳ Waiting 30 seconds for infrastructure to be ready...${NC}"
                sleep 30

                echo -e "${BLUE}🚀 Deploying tunnel configurations...${NC}"
                cd tunnel-configs && ./deploy-tunnels.sh && cd ..

                echo -e "${GREEN}🎉 Your applications are now accessible via:${NC}"
                echo "  • Dashboard: https://dashboard.$DOMAIN"
                echo "  • Code Server: https://code.$DOMAIN"
                echo "  • Monitoring: https://grafana.$DOMAIN"
                echo "  • Uptime: https://uptime.$DOMAIN"
                echo ""
                echo -e "${BLUE}🔒 Zero public IP exposure achieved!${NC}"
            else
                echo -e "${RED}❌ Tunnel setup failed. See manual setup instructions.${NC}"
            fi
        else
            echo -e "${YELLOW}ℹ️  Skipping automated tunnel setup. Run manually with:${NC}"
            echo "  source ./fetch-secrets.sh && ./setup-cloudflare-tunnels.sh"
        fi
    else
        echo -e "${YELLOW}⚠️  Cloudflare tunnel automation not configured${NC}"
        echo "Add tunnel secrets to Bitwarden for automated setup"
    fi

    show_summary

    echo ""
    echo -e "${GREEN}🎉 Always-free deployment completed successfully at $(date)${NC}"
    echo "Total monthly cost: $0 forever! 💸"
}

# Parse command line arguments
case "${1:-deploy}" in
    "deploy")
        main
        ;;
    "destroy")
        echo -e "${RED}⚠️  This will destroy ALL always-free infrastructure!${NC}"
        read -p "Are you sure? Type 'yes' to confirm: " -r
        if [[ $REPLY == "yes" ]]; then
            echo "Destroying infrastructure..."

            # Destroy OCI
            echo "Destroying Oracle Cloud resources..."
            if [ -d "../terragrunt/oci" ]; then
                echo "Destroying Oracle Cloud resources..."
                cd ../terragrunt/oci
                terragrunt run-all destroy -auto-approve
                cd ../../..
            fi

            # Destroy GCP
            if [ -d "../terragrunt/gcp" ]; then
                echo "Destroying Google Cloud resources..."
                cd ../terragrunt/gcp
                terragrunt run-all destroy -auto-approve
                cd ../../..
            fi

            echo -e "${GREEN}✓ All always-free infrastructure destroyed${NC}"
        else
            echo "Destruction cancelled."
        fi
        ;;
    "plan")
        echo "Planning always-free infrastructure changes..."

        # Plan OCI
        if [ -d "../terragrunt/oci" ]; then
            echo "Planning Oracle Cloud changes..."
            cd ../terragrunt/oci
            terragrunt run-all plan
            cd ../../..
        fi

        # Plan GCP
        if [ -d "../terragrunt/gcp" ]; then
            echo "Planning Google Cloud changes..."
            cd ../terragrunt/gcp
            terragrunt run-all plan
            cd ../../..
        fi
        ;;
    "help"|"--help"|"-h")
        echo "Always-Free Multi-Cloud Infrastructure Deployment"
        echo ""
        echo "Usage: $0 [command]"
        echo ""
        echo "Commands:"
        echo "  deploy   - Deploy always-free infrastructure (default)"
        echo "  destroy  - Destroy all infrastructure"
        echo "  plan     - Show planned changes"
        echo "  help     - Show this help message"
        echo ""
        echo "Environment Setup:"
        echo "  1. Copy .env.example to .env"
        echo "  2. Configure your Oracle Cloud and/or GCP credentials"
        echo "  3. Run: ./deploy.sh"
        echo ""
        echo "Providers Included:"
        echo "  • Oracle Cloud (always-free): Up to 4 instances, 200GB storage"
        echo "  • Google Cloud (always-free): 1 instance, 30GB storage"
        echo ""
        echo "For more information, see README.md"
        ;;
    *)
        echo "Unknown command: $1"
        echo "Use '$0 help' for usage information."
        exit 1
        ;;
esac
