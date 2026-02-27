#!/bin/bash

# Automated Cloudflare Tunnel Setup Script
# This script automatically creates and configures Cloudflare tunnels for both Oracle Cloud and GCP

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}🌐 Automated Cloudflare Tunnel Setup${NC}"

# Required environment variables check
required_vars=(
    "CLOUDFLARE_API_TOKEN"
    "CLOUDFLARE_ZONE_ID"
    "CLOUDFLARE_ACCOUNT_ID"
    "DOMAIN"
    "ORACLE_TUNNEL_NAME"
    "GCP_TUNNEL_NAME"
)

for var in "${required_vars[@]}"; do
    if [ -z "${!var}" ]; then
        echo -e "${RED}❌ Missing required environment variable: $var${NC}"
        echo "Run 'source ./fetch-secrets.sh' first to load all secrets"
        exit 1
    fi
done

# Function to call Cloudflare API
cf_api() {
    local method="$1"
    local endpoint="$2"
    local data="$3"
    
    if [ -n "$data" ]; then
        curl -s -X "$method" \
            "https://api.cloudflare.com/client/v4/$endpoint" \
            -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
            -H "Content-Type: application/json" \
            -d "$data"
    else
        curl -s -X "$method" \
            "https://api.cloudflare.com/client/v4/$endpoint" \
            -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
            -H "Content-Type: application/json"
    fi
}

# Function to create tunnel
create_tunnel() {
    local tunnel_name="$1"
    echo -e "${YELLOW}Creating tunnel: $tunnel_name${NC}"
    
    local response=$(cf_api "POST" "accounts/$CLOUDFLARE_ACCOUNT_ID/cfd_tunnel" \
        "{\"name\": \"$tunnel_name\", \"config_src\": \"cloudflare\"}")
    
    local tunnel_id=$(echo "$response" | jq -r '.result.id // empty')
    local tunnel_token=$(echo "$response" | jq -r '.result.token // empty')
    
    if [ -z "$tunnel_id" ] || [ "$tunnel_id" = "null" ]; then
        echo -e "${RED}❌ Failed to create tunnel $tunnel_name${NC}"
        echo "Response: $response"
        return 1
    fi
    
    echo -e "${GREEN}✅ Created tunnel $tunnel_name with ID: $tunnel_id${NC}"
    echo "$tunnel_id:$tunnel_token"
}

# Function to create DNS record
create_dns_record() {
    local subdomain="$1"
    local tunnel_id="$2"
    
    echo -e "${YELLOW}Creating DNS record: $subdomain.$DOMAIN${NC}"
    
    local response=$(cf_api "POST" "zones/$CLOUDFLARE_ZONE_ID/dns_records" \
        "{\"type\": \"CNAME\", \"name\": \"$subdomain\", \"content\": \"$tunnel_id.cfargotunnel.com\", \"ttl\": 1}")
    
    local record_id=$(echo "$response" | jq -r '.result.id // empty')
    
    if [ -z "$record_id" ] || [ "$record_id" = "null" ]; then
        echo -e "${YELLOW}⚠️  DNS record might already exist for $subdomain.$DOMAIN${NC}"
    else
        echo -e "${GREEN}✅ Created DNS record for $subdomain.$DOMAIN${NC}"
    fi
}

# Function to configure tunnel ingress
configure_tunnel() {
    local tunnel_id="$1"
    local config="$2"
    
    echo -e "${YELLOW}Configuring tunnel ingress rules...${NC}"
    
    local response=$(cf_api "PUT" "accounts/$CLOUDFLARE_ACCOUNT_ID/cfd_tunnel/$tunnel_id/configurations" "$config")
    
    local success=$(echo "$response" | jq -r '.success // false')
    
    if [ "$success" = "true" ]; then
        echo -e "${GREEN}✅ Tunnel configuration updated${NC}"
    else
        echo -e "${RED}❌ Failed to configure tunnel${NC}"
        echo "Response: $response"
        return 1
    fi
}

# Function to generate tunnel config file
generate_tunnel_config() {
    local tunnel_id="$1"
    local tunnel_token="$2"
    local config_file="$3"
    local services="$4"
    
    cat > "$config_file" << EOF
tunnel: $tunnel_id
credentials-file: /etc/cloudflared/$tunnel_id.json

ingress:
$services
  - service: http_status:404
EOF
    
    # Create credentials file
    local creds_file="/tmp/$tunnel_id.json"
    echo "{\"AccountTag\":\"$CLOUDFLARE_ACCOUNT_ID\",\"TunnelSecret\":\"$tunnel_token\",\"TunnelID\":\"$tunnel_id\"}" > "$creds_file"
    
    echo "Config written to: $config_file"
    echo "Credentials written to: $creds_file"
}

# Main execution
main() {
    echo -e "${BLUE}🚀 Starting automated tunnel setup for $DOMAIN${NC}"
    
    # Create Oracle Cloud tunnel
    echo -e "\n${BLUE}Setting up Oracle Cloud tunnel...${NC}"
    oracle_result=$(create_tunnel "$ORACLE_TUNNEL_NAME")
    oracle_tunnel_id=$(echo "$oracle_result" | cut -d':' -f1)
    oracle_tunnel_token=$(echo "$oracle_result" | cut -d':' -f2)
    
    # Create DNS records for Oracle apps
    create_dns_record "dashboard" "$oracle_tunnel_id"
    create_dns_record "code" "$oracle_tunnel_id"
    create_dns_record "calibre" "$oracle_tunnel_id"
    create_dns_record "audiobooks" "$oracle_tunnel_id"
    create_dns_record "lubelogger" "$oracle_tunnel_id"
    
    # Configure Oracle tunnel
    oracle_config='{
      "config": {
        "ingress": [
          {"hostname": "dashboard.'$DOMAIN'", "service": "http://localhost:30080"},
          {"hostname": "code.'$DOMAIN'", "service": "http://localhost:30080"},
          {"hostname": "calibre.'$DOMAIN'", "service": "http://localhost:30080"},
          {"hostname": "audiobooks.'$DOMAIN'", "service": "http://localhost:30080"},
          {"hostname": "lubelogger.'$DOMAIN'", "service": "http://localhost:30080"},
          {"service": "http_status:404"}
        ]
      }
    }'
    configure_tunnel "$oracle_tunnel_id" "$oracle_config"
    
    # Create GCP tunnel
    echo -e "\n${BLUE}Setting up GCP monitoring tunnel...${NC}"
    gcp_result=$(create_tunnel "$GCP_TUNNEL_NAME")
    gcp_tunnel_id=$(echo "$gcp_result" | cut -d':' -f1)
    gcp_tunnel_token=$(echo "$gcp_result" | cut -d':' -f2)
    
    # Create DNS records for GCP monitoring
    create_dns_record "grafana" "$gcp_tunnel_id"
    create_dns_record "uptime" "$gcp_tunnel_id"
    create_dns_record "prometheus" "$gcp_tunnel_id"
    
    # Configure GCP tunnel
    gcp_config='{
      "config": {
        "ingress": [
          {"hostname": "grafana.'$DOMAIN'", "service": "http://localhost:3000"},
          {"hostname": "uptime.'$DOMAIN'", "service": "http://localhost:3001"},
          {"hostname": "prometheus.'$DOMAIN'", "service": "http://localhost:9090"},
          {"service": "http_status:404"}
        ]
      }
    }'
    configure_tunnel "$gcp_tunnel_id" "$gcp_config"
    
    # Generate configuration files
    echo -e "\n${BLUE}Generating configuration files...${NC}"
    
    mkdir -p ./tunnel-configs
    
    # Oracle config
    oracle_services='  - hostname: "dashboard.'$DOMAIN'"
    service: http://localhost:30080
  - hostname: "code.'$DOMAIN'"
    service: http://localhost:30080
  - hostname: "calibre.'$DOMAIN'"
    service: http://localhost:30080
  - hostname: "audiobooks.'$DOMAIN'"
    service: http://localhost:30080
  - hostname: "lubelogger.'$DOMAIN'"
    service: http://localhost:30080'
    
    generate_tunnel_config "$oracle_tunnel_id" "$oracle_tunnel_token" \
        "./tunnel-configs/oracle-tunnel-config.yml" "$oracle_services"
    
    # GCP config  
    gcp_services='  - hostname: "grafana.'$DOMAIN'"
    service: http://localhost:3000
  - hostname: "uptime.'$DOMAIN'"
    service: http://localhost:3001
  - hostname: "prometheus.'$DOMAIN'"
    service: http://localhost:9090'
    
    generate_tunnel_config "$gcp_tunnel_id" "$gcp_tunnel_token" \
        "./tunnel-configs/gcp-tunnel-config.yml" "$gcp_services"
    
    # Create deployment script
    cat > ./tunnel-configs/deploy-tunnels.sh << 'EOF'
#!/bin/bash

# Deploy Oracle Cloud tunnel
echo "🚀 Deploying Oracle Cloud tunnel..."
if [ -f "oracle-tunnel-config.yml" ] && [ -f "oracle-tunnel-creds.json" ]; then
    scp oracle-tunnel-config.yml oracle-tunnel-creds.json ubuntu@oracle-k3s-control-plane.your-tailnet.ts.net:/tmp/
    ssh ubuntu@oracle-k3s-control-plane.your-tailnet.ts.net 'sudo mv /tmp/oracle-tunnel-config.yml /etc/cloudflared/config.yml && sudo mv /tmp/oracle-tunnel-creds.json /etc/cloudflared/ && sudo chown cloudflared:cloudflared /etc/cloudflared/* && sudo systemctl restart cloudflared'
fi

# Deploy GCP tunnel
echo "🚀 Deploying GCP tunnel..."
if [ -f "gcp-tunnel-config.yml" ] && [ -f "gcp-tunnel-creds.json" ]; then
    scp gcp-tunnel-config.yml gcp-tunnel-creds.json nixos@monitoring-hub.your-tailnet.ts.net:/tmp/
    ssh nixos@monitoring-hub.your-tailnet.ts.net 'sudo mv /tmp/gcp-tunnel-config.yml /etc/cloudflared/config.yml && sudo mv /tmp/gcp-tunnel-creds.json /etc/cloudflared/ && sudo chown cloudflared:cloudflared /etc/cloudflared/* && sudo systemctl restart cloudflared'
fi

echo "✅ All tunnels deployed! Check status with:"
echo "ssh ubuntu@oracle-k3s-control-plane.your-tailnet.ts.net 'sudo systemctl status cloudflared'"
echo "ssh nixos@monitoring-hub.your-tailnet.ts.net 'sudo systemctl status cloudflared'"
EOF
    
    chmod +x ./tunnel-configs/deploy-tunnels.sh
    
    # Copy credentials files to proper names
    cp "/tmp/$oracle_tunnel_id.json" "./tunnel-configs/oracle-tunnel-creds.json"
    cp "/tmp/$gcp_tunnel_id.json" "./tunnel-configs/gcp-tunnel-creds.json"
    
    echo -e "\n${GREEN}🎉 Tunnel setup complete!${NC}"
    echo -e "${BLUE}📋 Summary:${NC}"
    echo "  • Oracle Tunnel ID: $oracle_tunnel_id"
    echo "  • GCP Tunnel ID: $gcp_tunnel_id"
    echo "  • Configuration files: ./tunnel-configs/"
    echo ""
    echo -e "${BLUE}🚀 Next steps:${NC}"
    echo "1. Run: cd tunnel-configs && ./deploy-tunnels.sh"
    echo "2. Test access: https://dashboard.$DOMAIN"
    echo "3. Monitor: https://grafana.$DOMAIN"
    echo ""
    echo -e "${GREEN}Your tunnels are ready for zero public IP access! 🔒${NC}"
}

# Run main function
main "$@" 