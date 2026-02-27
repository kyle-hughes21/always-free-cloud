#!/bin/bash

# Helmfile Configuration Validator
# Checks for common configuration issues

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}🔍 Helmfile Configuration Validation${NC}"
echo "======================================"

VALIDATION_ERRORS=0
VALIDATION_WARNINGS=0

# Function to report validation error
validation_error() {
    echo -e "${RED}❌ ERROR: $1${NC}"
    VALIDATION_ERRORS=$((VALIDATION_ERRORS + 1))
}

# Function to report validation warning
validation_warning() {
    echo -e "${YELLOW}⚠️  WARNING: $1${NC}"
    VALIDATION_WARNINGS=$((VALIDATION_WARNINGS + 1))
}

# Function to report validation success  
validation_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

echo ""
echo -e "${BLUE}📋 Checking Helmfile syntax...${NC}"

# Check if helmfile.yaml exists and is valid YAML
if [ -f "helmfile.yaml" ]; then
    if command -v yq &> /dev/null; then
        if yq eval . helmfile.yaml > /dev/null 2>&1; then
            validation_success "Helmfile YAML syntax is valid"
        else
            validation_error "Helmfile YAML syntax is invalid"
        fi
    else
        validation_warning "yq not installed - skipping YAML syntax validation"
    fi
else
    validation_error "helmfile.yaml not found"
fi

echo ""
echo -e "${BLUE}📂 Checking chart directories...${NC}"

# Check if referenced chart directories exist
CHARTS=("audiobookshelf" "calibre" "code-server" "lubelogger")
for chart in "${CHARTS[@]}"; do
    if [ -d "$chart" ]; then
        if [ -f "$chart/Chart.yaml" ]; then
            validation_success "Chart directory $chart exists with Chart.yaml"
        else
            validation_error "Chart directory $chart exists but missing Chart.yaml"
        fi
    else
        validation_error "Chart directory $chart not found"
    fi
done

echo ""
echo -e "${BLUE}📄 Checking values files...${NC}"

# Check infrastructure values
INFRA_VALUES=("ingress-nginx.yaml" "postgresql.yaml")
for values_file in "${INFRA_VALUES[@]}"; do
    if [ -f "values/infrastructure/$values_file" ]; then
        validation_success "Infrastructure values file $values_file exists"
    else
        validation_error "Infrastructure values file $values_file missing"
    fi
done

# Check app values
APP_VALUES=("homer.yaml" "code-server.yaml" "calibre.yaml" "audiobookshelf.yaml" "lubelogger.yaml")
for values_file in "${APP_VALUES[@]}"; do
    if [ -f "values/apps/$values_file" ]; then
        validation_success "App values file $values_file exists"
    else
        validation_error "App values file $values_file missing"
    fi
done

echo ""
echo -e "${BLUE}🏗️ Checking chart values files...${NC}"

# Check chart-specific values files
for chart in "${CHARTS[@]}"; do
    if [ -f "$chart/values.yaml" ]; then
        validation_success "Chart $chart has values.yaml"
    else
        validation_warning "Chart $chart missing values.yaml (using defaults)"
    fi
done

echo ""
echo -e "${BLUE}🔗 Checking dependencies...${NC}"

# Check if PostgreSQL is properly configured for LubeLogger
if grep -q "databases/postgresql" helmfile.yaml; then
    validation_success "LubeLogger properly depends on PostgreSQL"
else
    validation_error "LubeLogger dependency on PostgreSQL not found"
fi

# Check ingress dependencies
if grep -q "ingress-nginx/ingress-nginx" helmfile.yaml; then
    validation_success "Applications properly depend on ingress-nginx"
else
    validation_error "Missing ingress-nginx dependencies"
fi

echo ""
echo -e "${BLUE}🌐 Checking repository URLs...${NC}"

# Validate repository URLs (basic check)
if grep -q "https://kubernetes.github.io/ingress-nginx" helmfile.yaml; then
    validation_success "ingress-nginx repository URL is correct"
else
    validation_error "ingress-nginx repository URL is incorrect"
fi

if grep -q "https://charts.bitnami.com/bitnami" helmfile.yaml; then
    validation_success "bitnami repository URL is correct"
else
    validation_error "bitnami repository URL is incorrect"
fi

if grep -q "https://codecentric.github.io/helm-charts" helmfile.yaml; then
    validation_success "codecentric repository URL is correct"
else
    validation_error "codecentric repository URL is incorrect"
fi

if grep -q "https://k8s-at-home.github.io/charts/" helmfile.yaml; then
    validation_success "k8s-at-home repository URL is updated"
else
    validation_warning "k8s-at-home repository URL may be outdated"
fi

echo ""
echo -e "${BLUE}⚙️ Checking environment configuration...${NC}"

# Check if environments section exists
if grep -q "environments:" helmfile.yaml; then
    validation_success "Environments section exists"
else
    validation_warning "No environments section found"
fi

# Check helmDefaults
if grep -q "helmDefaults:" helmfile.yaml; then
    validation_success "helmDefaults section exists"
else
    validation_warning "No helmDefaults section found"
fi

echo ""
echo -e "${BLUE}📊 Validation summary:${NC}"

if [ $VALIDATION_ERRORS -eq 0 ]; then
    echo -e "${GREEN}🎉 VALIDATION PASSED!${NC}"
    if [ $VALIDATION_WARNINGS -gt 0 ]; then
        echo -e "${YELLOW}Found $VALIDATION_WARNINGS warnings (non-critical)${NC}"
    else
        echo -e "${GREEN}No issues found!${NC}"
    fi
    echo ""
    echo -e "${GREEN}Helmfile is ready for deployment:${NC}"
    echo "helmfile apply"
    exit 0
else
    echo -e "${RED}❌ VALIDATION FAILED! Found $VALIDATION_ERRORS errors.${NC}"
    if [ $VALIDATION_WARNINGS -gt 0 ]; then
        echo -e "${YELLOW}Also found $VALIDATION_WARNINGS warnings.${NC}"
    fi
    echo ""
    echo -e "${RED}🚨 Fix these issues before deploying:${NC}"
    echo "1. Ensure all chart directories exist with Chart.yaml"
    echo "2. Create missing values files"
    echo "3. Verify repository URLs are correct"
    echo "4. Check Helmfile YAML syntax"
    exit 1
fi 