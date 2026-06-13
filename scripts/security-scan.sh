#!/usr/bin/env bash

# Streamlined Local Security Scanner for Always-Free Infrastructure
# Efficient security scanning using the best tools for each category

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCAN_TYPE="${1:-all}"
FAIL_ON_ISSUES="${2:-true}"

echo -e "${BLUE}🔐 Streamlined Security Scanner${NC}"
echo "=================================="
echo "Scan type: $SCAN_TYPE"
echo "Tools: Gitleaks + Terrascan + Trivy + Custom checks"
echo ""

# Track issues found
ISSUES_FOUND=0

# =================================
# Secret Scanning (Gitleaks Integration)
# =================================
secret_scanning() {
    echo -e "${BLUE}🔍 Scanning for secrets...${NC}"
    
    # Use Gitleaks if available, fallback to basic patterns
    if command -v gitleaks &> /dev/null; then
        echo "  Using Gitleaks for comprehensive secret detection..."
        if gitleaks detect --source . --config .gitleaks.toml --no-git 2>/dev/null; then
            echo -e "${GREEN}✅ Gitleaks: No secrets detected${NC}"
        else
            echo -e "${RED}❌ Gitleaks: Potential secrets found${NC}"
            ((ISSUES_FOUND++))
        fi
    else
        echo "  Gitleaks not found, using basic pattern matching..."
        basic_secret_patterns
    fi
    
    echo ""
}

basic_secret_patterns() {
    # Focused secret patterns (most critical)
    declare -a CRITICAL_PATTERNS=(
        # Cloud provider secrets
        'ocid1\.[a-z0-9]*\.[a-z0-9]*\.[a-z0-9-]*'
        'AKIA[0-9A-Z]{16}'
        'tskey-[a-zA-Z0-9]{48}'
        # Private keys and certificates
        '-----BEGIN[A-Z ]+PRIVATE KEY-----'
        # High-entropy strings that look like secrets
        '[a-zA-Z0-9+/]{40,}={0,2}'
    )
    
    local secrets_found=false
    
    for pattern in "${CRITICAL_PATTERNS[@]}"; do
        if grep -r -E "$pattern" . --exclude-dir=.git --exclude-dir=.terraform --exclude-dir=.tofu --exclude="*.md" 2>/dev/null | head -3; then
            echo -e "${RED}❌ Potential secret pattern found: ${pattern:0:30}...${NC}"
            secrets_found=true
            ((ISSUES_FOUND++))
        fi
    done
    
    if [ "$secrets_found" = false ]; then
        echo -e "${GREEN}✅ No critical secret patterns detected${NC}"
    fi
}

# =================================
# Infrastructure Security (Terrascan Integration)
# =================================
iac_scanning() {
    echo -e "${BLUE}🏗️ Infrastructure Security Scanning...${NC}"
    
    # Use Terrascan if available, fallback to basic checks
    if command -v terrascan &> /dev/null; then
        echo "  Using Terrascan for comprehensive IaC analysis..."
        if terrascan scan -d . -i terraform --non-recursive 2>/dev/null; then
            echo -e "${GREEN}✅ Terrascan: No high-severity issues found${NC}"
        else
            echo -e "${YELLOW}⚠️  Terrascan: Issues found (check output above)${NC}"
            ((ISSUES_FOUND++))
        fi
    else
        echo "  Terrascan not found, using basic infrastructure checks..."
        basic_iac_checks
    fi
    
    echo ""
}

basic_iac_checks() {
    local iac_issues=false
    
    # Critical infrastructure security checks
    echo "  → Checking for hardcoded sensitive values..."
    if grep -r -E '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}' modules/ terragrunt/ --include="*.tf" --include="*.hcl" 2>/dev/null | grep -v '0.0.0.0\|127.0.0.1\|10.0.0.0\|192.168.' | head -3; then
        echo -e "${YELLOW}⚠️  Found hardcoded IP addresses${NC}"
        iac_issues=true
        ((ISSUES_FOUND++))
    fi
    
    echo "  → Checking encryption settings..."
    if ! grep -r "encrypt.*=.*true" terragrunt/ > /dev/null 2>&1; then
        echo -e "${YELLOW}⚠️  Remote state encryption should be verified${NC}"
        iac_issues=true
        ((ISSUES_FOUND++))
    fi
    
    if [ "$iac_issues" = false ]; then
        echo -e "${GREEN}✅ Basic infrastructure checks passed${NC}"
    fi
}

# =================================
# Container & Kubernetes Security (Trivy Integration)
# =================================
container_k8s_scanning() {
    echo -e "${BLUE}🐳 Container & Kubernetes Security Scanning...${NC}"
    
    # Use Trivy if available, fallback to basic checks
    if command -v trivy &> /dev/null; then
        echo "  Using Trivy for comprehensive container/K8s analysis..."
        if trivy config . --format table --severity MEDIUM,HIGH,CRITICAL 2>/dev/null; then
            echo -e "${GREEN}✅ Trivy: No high-severity container/K8s issues found${NC}"
        else
            echo -e "${YELLOW}⚠️  Trivy: Issues found (check output above)${NC}"
            ((ISSUES_FOUND++))
        fi
    else
        echo "  Trivy not found, using basic container/K8s checks..."
        basic_container_k8s_checks
    fi
    
    echo ""
}

basic_container_k8s_checks() {
    local k8s_issues=false
    
    echo "  → Checking Kubernetes security contexts..."
    find modules/ -name "values.yaml" 2>/dev/null | while read -r file; do
        if grep -q "containers:" "$file" && ! grep -q "securityContext" "$file"; then
            echo -e "${YELLOW}⚠️  Missing security context in $file${NC}"
            k8s_issues=true
            ((ISSUES_FOUND++))
        fi
    done
    
    echo "  → Checking resource limits..."
    find modules/ -name "values.yaml" 2>/dev/null | while read -r file; do
        if grep -q "containers:" "$file" && ! grep -q "resources:" "$file"; then
            echo -e "${YELLOW}⚠️  No resource limits in $file${NC}"
            k8s_issues=true
            ((ISSUES_FOUND++))
        fi
    done
    
    echo "  → Checking for privileged containers..."
    if grep -r "privileged.*true" modules/ --include="*.yaml" --include="values.yaml" 2>/dev/null; then
        echo -e "${RED}❌ Privileged containers found${NC}"
        k8s_issues=true
        ((ISSUES_FOUND++))
    fi
    
    if [ "$k8s_issues" = false ]; then
        echo -e "${GREEN}✅ Basic container/K8s checks passed${NC}"
    fi
}

# =================================
# Git Security Check (Streamlined)
# =================================
git_security_check() {
    echo -e "${BLUE}📝 Git Security Check...${NC}"
    
    local git_issues=false
    
    # Check staged files for sensitive content
    if git rev-parse --git-dir > /dev/null 2>&1; then
        echo "  → Checking staged files..."
        if git diff --cached --name-only 2>/dev/null | grep -E "\.(key|pem|p12|pfx)$|\.env$|credentials\.json$"; then
            echo -e "${RED}❌ Sensitive files staged for commit!${NC}"
            git_issues=true
            ((ISSUES_FOUND++))
        fi
        
        # Check for large files
        echo "  → Checking for large files..."
        if git ls-files 2>/dev/null | xargs ls -la 2>/dev/null | awk '$5 > 1048576 {print $9, $5}' | head -1 | grep -q .; then
            echo -e "${YELLOW}⚠️  Large files found (might contain secrets):${NC}"
            git ls-files | xargs ls -la 2>/dev/null | awk '$5 > 1048576 {print "    " $9 " (" $5 " bytes)"}' | head -3
            git_issues=true
            ((ISSUES_FOUND++))
        fi
    else
        echo "  → Not in a git repository, skipping git checks"
    fi
    
    if [ "$git_issues" = false ]; then
        echo -e "${GREEN}✅ Git security checks passed${NC}"
    fi
    
    echo ""
}

# =================================
# Main execution
# =================================

case "$SCAN_TYPE" in
    "secrets")
        secret_scanning
        ;;
    "iac")
        iac_scanning
        ;;
    "containers"|"k8s")
        container_k8s_scanning
        ;;
    "git")
        git_security_check
        ;;
    "all"|"")
        secret_scanning
        iac_scanning
        container_k8s_scanning
        git_security_check
        ;;
    *)
        echo "Usage: $0 [all|secrets|iac|containers|git] [fail_on_issues]"
        echo ""
        echo "Scan types:"
        echo "  all          - Run all security scans (default)"
        echo "  secrets      - Secret detection (Gitleaks or patterns)"
        echo "  iac          - Infrastructure security (Terrascan or basic)"
        echo "  containers   - Container & K8s security (Trivy or basic)"
        echo "  git          - Git staging and file security"
        echo ""
        echo "Tools used:"
        echo "  • Gitleaks (if available) - Git secret detection"
        echo "  • Terrascan (if available) - IaC security analysis"
        echo "  • Trivy (if available) - Container & Kubernetes security"
        echo "  • Custom checks - Infrastructure-specific validations"
        echo ""
        echo "Note: App dependencies should be scanned in app repositories"
        echo ""
        echo "Install tools for best results:"
        echo "  brew install gitleaks trivy"
        echo "  # Terrascan: https://github.com/tenable/terrascan/releases"
        exit 1
        ;;
esac

# =================================
# Results Summary
# =================================

echo -e "${BLUE}📊 Security Scan Summary${NC}"
echo "=================================="

if [ "$ISSUES_FOUND" -eq 0 ]; then
    echo -e "${GREEN}🎉 No security issues found!${NC}"
    echo -e "${GREEN}✅ Ready to commit${NC}"
    echo ""
    echo -e "${BLUE}💡 Tip: Install all tools for enhanced scanning:${NC}"
    echo "  brew install gitleaks trivy"
    echo "  # Terrascan: https://github.com/tenable/terrascan/releases"
    echo ""
    echo -e "${BLUE}📝 Note: App dependencies are managed in app repositories${NC}"
    exit 0
else
    echo -e "${RED}❌ Found $ISSUES_FOUND security issue(s)${NC}"
    echo ""
    echo -e "${YELLOW}🔧 Quick fixes:${NC}"
    echo "1. Review and fix the issues above"
    echo "2. Move secrets to Bitwarden instead of code"
    echo "3. Add sensitive files to .gitignore"
    echo "4. Use 'git rm --cached <file>' to unstage sensitive files"
    echo ""
    echo -e "${BLUE}📝 Note: App dependencies are managed in app repositories${NC}"
    echo ""
    
    if [ "$FAIL_ON_ISSUES" = "true" ]; then
        echo -e "${RED}🚫 Blocking due to security issues${NC}"
        echo "   Run with 'false' as second argument to continue anyway"
        exit 1
    else
        echo -e "${YELLOW}⚠️  Continuing despite issues (fail_on_issues=false)${NC}"
        exit 0
    fi
fi 