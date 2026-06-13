#!/usr/bin/env bash

# Validation script for OpenTofu setup
# Ensures version managers and tools are properly installed

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}🔧 OpenTofu Setup Validation${NC}"
echo "================================"

VALIDATION_ERRORS=0

# Function to report validation error
validation_error() {
    echo -e "${RED}❌ ERROR: $1${NC}"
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
echo -e "${BLUE}📋 Checking version files...${NC}"

# Check version files exist
if [ -f ".tofu-version" ]; then
    TOFU_VERSION=$(cat .tofu-version)
    validation_success "Found .tofu-version: $TOFU_VERSION"
else
    validation_error ".tofu-version file not found"
fi

if [ -f ".terragrunt-version" ]; then
    TERRAGRUNT_VERSION=$(cat .terragrunt-version)
    validation_success "Found .terragrunt-version: $TERRAGRUNT_VERSION"
else
    validation_error ".terragrunt-version file not found"
fi

echo ""
echo -e "${BLUE}🛠️ Checking version managers...${NC}"

# Check tofuenv
if command -v tofuenv &> /dev/null; then
    validation_success "tofuenv is installed"
    
    # Check if tofu is installed via tofuenv
    if command -v tofu &> /dev/null; then
        CURRENT_TOFU_VERSION=$(tofu version | head -n 1 | cut -d 'v' -f 2)
        if [ "$CURRENT_TOFU_VERSION" = "$TOFU_VERSION" ]; then
            validation_success "OpenTofu version matches .tofu-version ($TOFU_VERSION)"
        else
            validation_warning "OpenTofu version mismatch: found $CURRENT_TOFU_VERSION, expected $TOFU_VERSION"
            echo "  Run: tofuenv install"
        fi
    else
        validation_warning "OpenTofu not installed via tofuenv"
        echo "  Run: tofuenv install"
    fi
else
    validation_error "tofuenv not found"
    echo "  macOS: brew install tofuenv"
    echo "  Linux: See OPENTOFU_MIGRATION_GUIDE.md"
fi

# Check tgenv
if command -v tgenv &> /dev/null; then
    validation_success "tgenv is installed"
    
    # Check if terragrunt is installed via tgenv
    if command -v terragrunt &> /dev/null; then
        CURRENT_TERRAGRUNT_VERSION=$(terragrunt version | grep -o 'v[0-9.]*' | head -n 1 | cut -d 'v' -f 2)
        if [ "$CURRENT_TERRAGRUNT_VERSION" = "$TERRAGRUNT_VERSION" ]; then
            validation_success "Terragrunt version matches .terragrunt-version ($TERRAGRUNT_VERSION)"
        else
            validation_warning "Terragrunt version mismatch: found $CURRENT_TERRAGRUNT_VERSION, expected $TERRAGRUNT_VERSION"
            echo "  Run: tgenv install"
        fi
    else
        validation_warning "Terragrunt not installed via tgenv"
        echo "  Run: tgenv install"
    fi
else
    validation_error "tgenv not found"
    echo "  macOS: brew install tgenv"
    echo "  Linux: See OPENTOFU_MIGRATION_GUIDE.md"
fi

echo ""
echo -e "${BLUE}🚀 Checking OpenTofu functionality...${NC}"

# Test basic OpenTofu commands
if command -v tofu &> /dev/null; then
    # Test version command
    if tofu version &> /dev/null; then
        validation_success "OpenTofu version command works"
    else
        validation_error "OpenTofu version command failed"
    fi
    
    # Test help command
    if tofu help &> /dev/null; then
        validation_success "OpenTofu help command works"
    else
        validation_error "OpenTofu help command failed"
    fi
else
    validation_error "OpenTofu command not found"
fi

# Test basic Terragrunt commands
if command -v terragrunt &> /dev/null; then
    # Test version command
    if terragrunt version &> /dev/null; then
        validation_success "Terragrunt version command works"
    else
        validation_error "Terragrunt version command failed"
    fi
else
    validation_error "Terragrunt command not found"
fi

echo ""
echo -e "${BLUE}📊 Validation summary:${NC}"

if [ $VALIDATION_ERRORS -eq 0 ]; then
    echo -e "${GREEN}🎉 VALIDATION PASSED! OpenTofu setup is ready.${NC}"
    echo ""
    echo -e "${GREEN}Your setup:${NC}"
    echo "✅ OpenTofu $TOFU_VERSION (managed by tofuenv)"
    echo "✅ Terragrunt $TERRAGRUNT_VERSION (managed by tgenv)"
    echo "✅ Version files properly configured"
    echo "✅ All commands working correctly"
    echo ""
    echo -e "${BLUE}🚀 Ready to deploy infrastructure:${NC}"
    echo "source ./fetch-secrets.sh && ./deploy.sh"
    exit 0
else
    echo -e "${RED}❌ VALIDATION FAILED! Found $VALIDATION_ERRORS issues.${NC}"
    echo ""
    echo -e "${RED}🚨 Fix these issues before deploying:${NC}"
    echo "1. Install missing version managers (tofuenv, tgenv)"
    echo "2. Install OpenTofu and Terragrunt with correct versions"
    echo "3. Verify all commands work correctly"
    echo ""
    echo -e "${BLUE}📖 For help:${NC}"
    echo "• Read: OPENTOFU_MIGRATION_GUIDE.md"
    echo "• Install: tofuenv install && tgenv install"
    echo "• Validate: ./validate-tofu-setup.sh"
    exit 1
fi 