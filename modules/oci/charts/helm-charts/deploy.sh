#!/bin/bash

# Helmfile Deployment Script for Oracle Cloud K3s Applications
# Deploys all self-hosted applications using Helmfile

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
KUBECONFIG_DEFAULT="$HOME/.kube/oracle-k3s-config"
DOMAIN_DEFAULT="your-domain.com"
HELMFILE_PATH="$(dirname "$0")/helmfile.yaml"

echo -e "${BLUE}🚀 Oracle Cloud K3s Application Deployment${NC}"
echo "=============================================="

# Function to check prerequisites
check_prerequisites() {
    echo -e "${YELLOW}📋 Checking prerequisites...${NC}"
    
    # Check if helmfile is installed
    if ! command -v helmfile &> /dev/null; then
        echo -e "${RED}❌ Helmfile not found. Please install it first:${NC}"
        echo "  macOS: brew install helmfile"
        echo "  Linux: curl -L https://github.com/roboll/helmfile/releases/latest/download/helmfile_linux_amd64 -o helmfile && chmod +x helmfile && sudo mv helmfile /usr/local/bin/"
        exit 1
    fi
    
    # Check if helm is installed
    if ! command -v helm &> /dev/null; then
        echo -e "${RED}❌ Helm not found. Please install it first:${NC}"
        echo "  curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash"
        exit 1
    fi
    
    # Check if kubectl is installed
    if ! command -v kubectl &> /dev/null; then
        echo -e "${RED}❌ kubectl not found. Please install it first:${NC}"
        echo "  macOS: brew install kubectl"
        echo "  Linux: curl -LO https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
        exit 1
    fi
    
    echo -e "${GREEN}✓ All tools are installed${NC}"
}

# Function to validate kubeconfig
validate_kubeconfig() {
    echo -e "${YELLOW}🔗 Validating Kubernetes connection...${NC}"
    
    # Use provided kubeconfig or default
    KUBECONFIG="${KUBECONFIG:-$KUBECONFIG_DEFAULT}"
    
    if [ ! -f "$KUBECONFIG" ]; then
        echo -e "${RED}❌ Kubeconfig not found at: $KUBECONFIG${NC}"
        echo "Please set up your kubeconfig first. See ../../../../SETUP_GUIDE.md for instructions."
        exit 1
    fi
    
    export KUBECONFIG
    
    # Test connection
    if ! kubectl cluster-info &> /dev/null; then
        echo -e "${RED}❌ Cannot connect to Kubernetes cluster${NC}"
        echo "Please check your kubeconfig and cluster status."
        exit 1
    fi
    
    # Get cluster info
    CLUSTER_VERSION=$(kubectl version --short 2>/dev/null | grep "Server Version" | cut -d' ' -f3 || echo "unknown")
    NODE_COUNT=$(kubectl get nodes --no-headers 2>/dev/null | wc -l || echo "0")
    
    echo -e "${GREEN}✓ Connected to cluster${NC}"
    echo "  Cluster version: $CLUSTER_VERSION"
    echo "  Node count: $NODE_COUNT"
}

# Function to validate domain configuration
validate_domain() {
    echo -e "${YELLOW}🌐 Checking domain configuration...${NC}"
    
    # Use domain from environment or command line
    if [ -n "$DOMAIN" ]; then
        DOMAIN_TO_USE="$DOMAIN"
        echo -e "${GREEN}✓ Using domain from environment: $DOMAIN_TO_USE${NC}"
    else
        # Check if domain is still default
        if grep -q "your-domain.com" "$HELMFILE_PATH" values/apps/*.yaml 2>/dev/null; then
            echo -e "${YELLOW}⚠️  Default domain detected in configuration files${NC}"
            echo ""
            read -p "Enter your domain name (e.g., hugheshome.org): " DOMAIN_INPUT
            DOMAIN_TO_USE=${DOMAIN_INPUT:-$DOMAIN_DEFAULT}
        else
            echo -e "${GREEN}✓ Domain configuration looks good${NC}"
            return
        fi
    fi
    
    if [ "$DOMAIN_TO_USE" != "$DOMAIN_DEFAULT" ]; then
        echo -e "${BLUE}📝 Updating domain configuration to: $DOMAIN_TO_USE${NC}"
        # Update domain in all configuration files
        find values/ -name "*.yaml" -exec sed -i.bak "s/your-domain.com/$DOMAIN_TO_USE/g" {} \;
        sed -i.bak "s/your-domain.com/$DOMAIN_TO_USE/g" "$HELMFILE_PATH"
        
        # Update Cloudflare API token if available
        if [ -n "$CLOUDFLARE_API_TOKEN" ]; then
            echo -e "${BLUE}🔐 Configuring Cloudflare API token for cert-manager...${NC}"
            if [ -f "values/infrastructure/cert-manager.yaml" ]; then
                sed -i.bak "s/your-cloudflare-token-here/$CLOUDFLARE_API_TOKEN/g" values/infrastructure/cert-manager.yaml
                sed -i.bak "s/your-email@gmail.com/${ACME_EMAIL:-admin@$DOMAIN_TO_USE}/g" values/infrastructure/cert-manager.yaml
                sed -i.bak "s/hugheshome.org/$DOMAIN_TO_USE/g" values/infrastructure/cert-manager.yaml
                echo -e "${GREEN}✓ Cloudflare configuration updated${NC}"
            fi
        fi
        
        echo -e "${GREEN}✓ Domain updated to: $DOMAIN_TO_USE${NC}"
    else
        echo -e "${YELLOW}⚠️  Using default domain. Consider setting up a real domain with Cloudflare.${NC}"
        echo "    See ../../../../SETUP_GUIDE.md for instructions."
    fi
}

# Function to show deployment plan
show_deployment_plan() {
    echo -e "${YELLOW}📋 Deployment Plan${NC}"
    echo "=================="
    echo ""
    echo -e "${BLUE}Infrastructure:${NC}"
    echo "  • NGINX Ingress Controller (NodePort for Tailscale Serve)"
    echo "  • Cert-Manager (SSL certificates)"
    echo "  • PostgreSQL (Shared database)"
    
    echo ""
    echo -e "${BLUE}Applications:${NC}"
    echo "  • Homer Dashboard (Central hub)"
    echo "  • Code Server (VS Code in browser)"
    echo "  • Nextcloud (File storage & sync)"
    echo "  • Calibre Web (Ebook library)"
    echo "  • Audiobookshelf (Audiobooks & podcasts)"
    echo "  • LubeLogger (Vehicle maintenance)"
    echo ""
    echo -e "${BLUE}Monitoring (Optional):${NC}"
    echo "  • Prometheus Stack (Metrics)"
    echo "  • Uptime Kuma (Service monitoring)"
    echo ""
}

# Function to deploy applications
deploy_applications() {
    echo -e "${YELLOW}🚀 Starting deployment...${NC}"
    
    # Change to helmfile directory
    cd "$(dirname "$0")"
    
    # Update helm repositories
    echo -e "${BLUE}📦 Updating Helm repositories...${NC}"
    helmfile repos
    
    # Deploy infrastructure first (priority -100 to -80)
    echo -e "${BLUE}🏗️  Deploying infrastructure...${NC}"
    helmfile -l priority=-100,-90,-80 apply --skip-deps
    
    # Wait for infrastructure to be ready
    echo -e "${BLUE}⏳ Waiting for infrastructure to be ready...${NC}"
    kubectl wait --for=condition=Ready pods -l app.kubernetes.io/name=ingress-nginx -n ingress-nginx --timeout=300s
    kubectl wait --for=condition=Ready pods -l app.kubernetes.io/name=cert-manager -n cert-manager --timeout=300s
    
    # Deploy databases
    echo -e "${BLUE}🗄️  Deploying databases...${NC}"
    helmfile -l priority=-80 apply --skip-deps
    
    # Wait for databases to be ready
    echo -e "${BLUE}⏳ Waiting for databases to be ready...${NC}"
    kubectl wait --for=condition=Ready pods -l app.kubernetes.io/name=postgresql -n databases --timeout=300s
    
    # Deploy applications
    echo -e "${BLUE}📱 Deploying applications...${NC}"
    helmfile -l priority=-70,-60,-50,-40,-30,-20 apply --skip-deps
    
    # Deploy monitoring (if enabled)
    if grep -q "monitoring.enabled: true" values/apps/*.yaml 2>/dev/null; then
        echo -e "${BLUE}📊 Deploying monitoring...${NC}"
        helmfile -l priority=-10 apply --skip-deps
    fi
    
    echo -e "${GREEN}✅ Deployment completed successfully!${NC}"
}

# Function to show access information
show_access_info() {
    echo -e "${BLUE}🎉 Deployment Complete!${NC}"
    echo "======================="
    echo ""
    echo -e "${GREEN}📱 Application Access:${NC}"
    echo "Your applications are accessible via Tailscale Serve at:"
    echo ""
    echo -e "${BLUE}Main URL:${NC} https://oracle-k3s-control-plane.your-tailnet.ts.net"
    echo ""
    # Detect the domain being used
    CONFIGURED_DOMAIN=$(grep -o '[a-zA-Z0-9][a-zA-Z0-9-]*\.[a-zA-Z]{2,}' values/apps/homer.yaml | head -n1 || echo "your-domain.com")
    
    if [ "$CONFIGURED_DOMAIN" != "your-domain.com" ]; then
        echo -e "${GREEN}🌍 Professional Domain Access:${NC}"
        echo "Your applications are available at these professional URLs:"
        echo ""
        echo "  • Dashboard:     https://dashboard.$CONFIGURED_DOMAIN"
        echo "  • Code Server:   https://code.$CONFIGURED_DOMAIN"
        echo "  • Calibre:       https://calibre.$CONFIGURED_DOMAIN"
        echo "  • Audiobookshelf: https://audiobooks.$CONFIGURED_DOMAIN"
        echo "  • LubeLogger:    https://lubelogger.$CONFIGURED_DOMAIN"
        echo ""
        echo -e "${BLUE}✨ No /etc/hosts entries needed - these work globally!${NC}"
        echo -e "${GREEN}🛡️  Protected by Cloudflare with automatic HTTPS${NC}"
    else
        echo -e "${GREEN}Individual Applications (with /etc/hosts):${NC}"
        
        # Get Tailscale IP
        TAILSCALE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null || echo "100.x.x.x")
        
        echo "Add to your /etc/hosts file:"
        echo ""
        echo "$TAILSCALE_IP dashboard.your-domain.com"
        echo "$TAILSCALE_IP code.your-domain.com"
        echo "$TAILSCALE_IP calibre.your-domain.com"
        echo "$TAILSCALE_IP audiobooks.your-domain.com"
        echo "$TAILSCALE_IP lubelogger.your-domain.com"
    fi
    echo ""
    echo -e "${YELLOW}📋 Next Steps:${NC}"
    if [ "$CONFIGURED_DOMAIN" != "your-domain.com" ]; then
        echo "1. Configure DNS in Cloudflare Dashboard (if not done yet)"
        echo "2. Wait 2-3 minutes for all services to start"
        echo "3. Wait 5-10 minutes for SSL certificates to be issued"
        echo "4. Visit https://dashboard.$CONFIGURED_DOMAIN to see your dashboard"
        echo "5. Set up Cloudflare security features (optional)"
    else
        echo "1. Update your /etc/hosts file with the entries above"
        echo "2. Wait 2-3 minutes for all services to start"
        echo "3. Visit https://dashboard.your-domain.com to see your dashboard"
        echo "4. Consider setting up a real domain with Cloudflare"
    fi
    echo ""
    echo -e "${BLUE}📖 Documentation:${NC}"
    if [ "$CONFIGURED_DOMAIN" != "your-domain.com" ]; then
        echo "• See ../../../../SETUP_GUIDE.md for complete setup and access instructions"
        echo "• See ../../../../SECRETS_MANAGEMENT.md for credential management"
    else
        echo "• See ../../../../SETUP_GUIDE.md for complete setup and access instructions"
        echo "• See ../../../../SECRETS_MANAGEMENT.md for credential management"
    fi
    echo "• Check module/oci/k3s/helm-charts/README.md for application information"
}

# Function to show help
show_help() {
    echo "Usage: $0 [OPTION]"
    echo ""
    echo "Deploy Oracle Cloud K3s applications using Helmfile"
    echo ""
    echo "Options:"
    echo "  -h, --help              Show this help message"
    echo "  -c, --check             Check prerequisites only"
    echo "  -p, --plan              Show deployment plan without deploying"
    echo "  -d, --domain DOMAIN     Set domain name for applications"
    echo "  -k, --kubeconfig PATH   Path to kubeconfig file"
    echo ""
    echo "Examples:"
    echo "  $0                      Deploy all applications"
    echo "  $0 -c                   Check prerequisites"
    echo "  $0 -d example.com       Deploy with custom domain"
    echo "  $0 -k ~/.kube/config    Use specific kubeconfig"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        -c|--check)
            check_prerequisites
            validate_kubeconfig
            exit 0
            ;;
        -p|--plan)
            show_deployment_plan
            exit 0
            ;;
        -d|--domain)
            DOMAIN="$2"
            shift 2
            ;;
        -k|--kubeconfig)
            KUBECONFIG="$2"
            shift 2
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            show_help
            exit 1
            ;;
    esac
done

# Main execution
main() {
    check_prerequisites
    validate_kubeconfig
    validate_domain
    show_deployment_plan
    
    echo ""
    read -p "Do you want to proceed with the deployment? (y/N): " -n 1 -r
    echo
    
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        deploy_applications
        show_access_info
    else
        echo -e "${YELLOW}Deployment cancelled.${NC}"
        exit 0
    fi
}

# Run main function
main "$@" 