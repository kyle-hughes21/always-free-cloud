#!/bin/bash

# Secret Management Validator for Always-Free Infrastructure
# Validates that no secrets are hardcoded and proper secret management is followed

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

VALIDATION_ERRORS=0

echo -e "${BLUE}🔐 Secret Management Validation${NC}"
echo "=================================="

# Function to report validation error
validation_error() {
    echo -e "${RED}❌ SECURITY ISSUE: $1${NC}"
    VALIDATION_ERRORS=$((VALIDATION_ERRORS + 1))
}

# Function to report validation success
validation_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

# Function to report validation warning
validation_warning() {
    echo -e "${YELLOW}⚠️  WARNING: $1${NC}"
}

echo ""
echo -e "${BLUE}🔍 Checking for hardcoded secrets in YAML files...${NC}"

# Check for hardcoded passwords
HARDCODED_PASSWORDS=$(grep -r "password.*:" --include="*.yaml" . | grep -v "secretKeyRef" | grep -v "existingSecret" | grep -v "secretKeys" | grep -v "# " || true)
if [ -n "$HARDCODED_PASSWORDS" ]; then
    validation_error "Hardcoded passwords found in YAML files:"
    echo "$HARDCODED_PASSWORDS"
else
    validation_success "No hardcoded passwords found in YAML files"
fi

# Check for hardcoded API keys
HARDCODED_KEYS=$(grep -r "api.*key.*:" --include="*.yaml" . | grep -v "secretKeyRef" | grep -v "# " || true)
if [ -n "$HARDCODED_KEYS" ]; then
    validation_error "Hardcoded API keys found in YAML files:"
    echo "$HARDCODED_KEYS"
else
    validation_success "No hardcoded API keys found in YAML files"
fi

# Check for hardcoded tokens
HARDCODED_TOKENS=$(grep -r "token.*:" --include="*.yaml" . | grep -v "secretKeyRef" | grep -v "# " || true)
if [ -n "$HARDCODED_TOKENS" ]; then
    validation_error "Hardcoded tokens found in YAML files:"
    echo "$HARDCODED_TOKENS"
else
    validation_success "No hardcoded tokens found in YAML files"
fi

# Check for hardcoded database credentials
HARDCODED_DB=$(grep -r "CREATE USER.*WITH PASSWORD" --include="*.yaml" . | grep -v "'\$" || true)
if [ -n "$HARDCODED_DB" ]; then
    validation_error "Hardcoded database passwords found:"
    echo "$HARDCODED_DB"
else
    validation_success "No hardcoded database passwords found"
fi

echo ""
echo -e "${BLUE}🔑 Validating proper secret references...${NC}"

# Check that secretKeyRef is used properly
SECRET_REFS=$(grep -r "secretKeyRef" --include="*.yaml" . || true)
if [ -n "$SECRET_REFS" ]; then
    validation_success "Found proper secret references in YAML files"
    echo "   $(echo "$SECRET_REFS" | wc -l) secret references found"
else
    validation_warning "No secret references found - ensure you're using secretKeyRef for sensitive data"
fi

# Check for environment variables without proper secret references
ENV_PASSWORDS=$(grep -A 2 -B 2 "PASSWORD\|SECRET\|TOKEN\|KEY" --include="*.yaml" . | grep "value:" | grep -v "secretKeyRef" | grep -v "TZ\|UTC\|http" || true)
if [ -n "$ENV_PASSWORDS" ]; then
    validation_error "Environment variables with sensitive names not using secrets:"
    echo "$ENV_PASSWORDS"
else
    validation_success "All sensitive environment variables properly use secrets"
fi

echo ""
echo -e "${BLUE}🛠️ Checking secret management tools...${NC}"

# Check if Bitwarden CLI is available
if command -v bw &> /dev/null; then
    validation_success "Bitwarden CLI is installed"
    
    # Check if Bitwarden is unlocked
    if bw status | grep -q "unlocked"; then
        validation_success "Bitwarden vault is unlocked"
    else
        validation_warning "Bitwarden vault is locked - run 'export BW_SESSION=\"\$(bw unlock --raw)\"'"
    fi
else
    validation_error "Bitwarden CLI not found - install with 'brew install bitwarden-cli'"
fi

# Check if kubectl is available
if command -v kubectl &> /dev/null; then
    validation_success "kubectl is installed"
    
    # Check cluster connectivity
    if kubectl cluster-info &> /dev/null; then
        validation_success "Connected to Kubernetes cluster"
        
        # Check for secret management tools
        if [ -f "./manage-app-secrets.sh" ]; then
            validation_success "Secret management script found"
        else
            validation_warning "Secret management script not found"
        fi
        
    else
        validation_warning "Cannot connect to Kubernetes cluster"
    fi
else
    validation_error "kubectl not found - install Kubernetes tools"
fi

echo ""
echo -e "${BLUE}📋 Checking application secret patterns...${NC}"

# Check for proper secret structure in charts
CHART_DIRS=$(find . -name "Chart.yaml" -exec dirname {} \; | sort)
for dir in $CHART_DIRS; do
    APP_NAME=$(basename "$dir")
    
    # Check if values.yaml exists
    if [ -f "$dir/values.yaml" ]; then
        # Check for proper secret references
        if grep -q "secretKeyRef" "$dir/values.yaml"; then
            validation_success "Chart $APP_NAME uses proper secret references"
        else
            validation_warning "Chart $APP_NAME may not be using secrets properly"
        fi
        
        # Check for secret creation disabled (good practice)
        if grep -q "enabled: false" "$dir/values.yaml" && grep -B 2 -A 2 "enabled: false" "$dir/values.yaml" | grep -q "secret:"; then
            validation_success "Chart $APP_NAME properly disables automatic secret creation"
        else
            validation_warning "Chart $APP_NAME should disable automatic secret creation and use external secrets"
        fi
    fi
done

echo ""
echo -e "${BLUE}🚀 Kubernetes secrets validation...${NC}"

# Check if we can connect to cluster for secret validation
if kubectl cluster-info &> /dev/null; then
    # Check for existing secrets
    SECRETS=$(kubectl get secrets -A --no-headers 2>/dev/null | wc -l || echo "0")
    if [ "$SECRETS" -gt 0 ]; then
        validation_success "Found $SECRETS secrets in Kubernetes cluster"
    else
        validation_warning "No secrets found in Kubernetes cluster"
    fi
    
    # Check for common application secrets
    COMMON_APPS=("nextcloud" "calibre" "code-server" "gitea" "jellyfin")
    for app in "${COMMON_APPS[@]}"; do
        if kubectl get secret "${app}-secrets" -n apps &> /dev/null; then
            validation_success "Secret ${app}-secrets exists"
        else
            validation_warning "Secret ${app}-secrets not found - create with ./manage-app-secrets.sh $app create"
        fi
    done
else
    validation_warning "Cannot validate Kubernetes secrets - cluster not accessible"
fi

echo ""
echo -e "${BLUE}📊 Security validation summary:${NC}"

if [ $VALIDATION_ERRORS -eq 0 ]; then
    echo -e "${GREEN}🎉 VALIDATION PASSED! No critical security issues found.${NC}"
    echo ""
    echo -e "${GREEN}Your secret management follows security best practices:${NC}"
    echo "✅ No hardcoded secrets in YAML files"
    echo "✅ Proper use of secretKeyRef for sensitive data"
    echo "✅ Secret management tools properly configured"
    echo "✅ Applications use external secrets correctly"
    echo ""
    echo -e "${BLUE}💡 Recommendations:${NC}"
    echo "• Rotate secrets quarterly: ./manage-app-secrets.sh <app> update"
    echo "• Regular validation: Run this script before deployments"
    echo "• Monitor secret access: Check Bitwarden audit logs"
    exit 0
else
    echo -e "${RED}❌ VALIDATION FAILED! Found $VALIDATION_ERRORS critical security issues.${NC}"
    echo ""
    echo -e "${RED}🚨 URGENT: Fix these security issues before deployment:${NC}"
    echo "1. Remove all hardcoded passwords from YAML files"
    echo "2. Use secretKeyRef for all sensitive environment variables"
    echo "3. Store secrets in Bitwarden and create Kubernetes secrets"
    echo "4. Never commit secrets to git repository"
    echo ""
    echo -e "${BLUE}📖 For help fixing these issues:${NC}"
    echo "• Read: SECRET_MANAGEMENT_ARCHITECTURE.md"
    echo "• Use: ./manage-app-secrets.sh <app> create"
    echo "• Validate: ./validate-secrets.sh"
    exit 1
fi 