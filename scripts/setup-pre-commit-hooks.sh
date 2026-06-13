#!/usr/bin/env bash

# Pre-commit Hook Setup for Security Scanning
# This script installs git hooks to run security scans before commits

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
HOOKS_DIR="$REPO_ROOT/.git/hooks"

echo -e "${BLUE}🔧 Setting up pre-commit security hooks...${NC}"
echo ""

# Check if we're in a git repository
if [ ! -d "$REPO_ROOT/.git" ]; then
    echo -e "${RED}❌ Not in a git repository${NC}"
    exit 1
fi

# Create hooks directory if it doesn't exist
mkdir -p "$HOOKS_DIR"

# =================================
# Create pre-commit hook
# =================================

cat > "$HOOKS_DIR/pre-commit" << 'EOF'
#!/bin/bash

# Pre-commit security scan hook
# Automatically runs security checks before each commit

echo "🔐 Running pre-commit security scan..."

# Get the script directory relative to git root
SCRIPT_DIR="$(git rev-parse --show-toplevel)/scripts"

if [ -f "$SCRIPT_DIR/security-scan.sh" ]; then
    # Run security scan
    "$SCRIPT_DIR/security-scan.sh" "all" "true"
    scan_result=$?
    
    if [ $scan_result -ne 0 ]; then
        echo ""
        echo "❌ Security scan failed!"
        echo "   Fix the issues above or run:"
        echo "   git commit --no-verify"
        echo "   (to bypass this check - NOT recommended)"
        exit 1
    fi
    
    echo "✅ Security scan passed"
else
    echo "⚠️  Security scan script not found at $SCRIPT_DIR/security-scan.sh"
    echo "   Continuing without security scan..."
fi

exit 0
EOF

# Make pre-commit hook executable
chmod +x "$HOOKS_DIR/pre-commit"

echo -e "${GREEN}✅ Pre-commit hook installed${NC}"
echo ""

# =================================
# Create pre-push hook (optional)
# =================================

read -p "Install pre-push hook for additional security checks? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    cat > "$HOOKS_DIR/pre-push" << 'EOF'
#!/bin/bash

# Pre-push security scan hook
# Runs comprehensive security checks before pushing

echo "🚀 Running pre-push security validation..."

SCRIPT_DIR="$(git rev-parse --show-toplevel)/scripts"

if [ -f "$SCRIPT_DIR/security-scan.sh" ]; then
    # Run comprehensive scan
    echo "  → Checking secrets..."
    "$SCRIPT_DIR/security-scan.sh" "secrets" "true" || exit 1
    
    echo "  → Checking IaC security..."
    "$SCRIPT_DIR/security-scan.sh" "iac" "true" || exit 1
    
    echo "  → Checking dependencies..."
    "$SCRIPT_DIR/security-scan.sh" "dependencies" "false"  # Warning only
    
    echo "✅ All security checks passed"
else
    echo "⚠️  Security scan script not found"
fi

exit 0
EOF

    chmod +x "$HOOKS_DIR/pre-push"
    echo -e "${GREEN}✅ Pre-push hook installed${NC}"
fi

echo ""

# =================================
# Create commit message template
# =================================

read -p "Set up secure commit message template? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    cat > "$REPO_ROOT/.gitmessage" << 'EOF'
# <type>(<scope>): <subject>
#
# <body>
#
# <footer>
#
# Type can be:
#   feat     (new feature)
#   fix      (bug fix)
#   docs     (documentation)
#   style    (formatting, missing semi colons, etc)
#   refactor (refactoring production code)
#   test     (adding tests, refactoring test)
#   chore    (updating build tasks, package manager configs, etc)
#   security (security-related changes)
#
# Security Checklist:
# [ ] No secrets or credentials in this commit
# [ ] No hardcoded IPs or sensitive URLs
# [ ] No API keys or tokens
# [ ] Configuration follows security best practices
# [ ] Dependencies are up to date
#
# Remember: This commit message will be public!
EOF

    git config commit.template .gitmessage
    echo -e "${GREEN}✅ Commit message template configured${NC}"
fi

echo ""

# =================================
# Git security configuration
# =================================

echo -e "${BLUE}🔧 Configuring git security settings...${NC}"

# Enable commit signing if GPG is available
if command -v gpg &> /dev/null && gpg --list-secret-keys &> /dev/null; then
    read -p "Enable GPG commit signing? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        git config commit.gpgsign true
        echo -e "${GREEN}✅ GPG commit signing enabled${NC}"
    fi
fi

# Set up gitignore patterns for security
if [ ! -f "$REPO_ROOT/.gitignore" ]; then
    echo "Creating .gitignore..."
    cat > "$REPO_ROOT/.gitignore" << 'EOF'
# Security-sensitive files
*.key
*.pem
*.p12
*.pfx
.env
.env.*
credentials.json
auth.json

# IDE files
.vscode/
.idea/
*.swp
*.swo

# OS files  
.DS_Store
Thumbs.db

# Logs
*.log
logs/

# Temporary files
*.tmp
*.temp
*.cache
EOF
else
    echo "Adding security patterns to existing .gitignore..."
    
    # Add security patterns if not already present
    grep -q "*.key" "$REPO_ROOT/.gitignore" || echo "*.key" >> "$REPO_ROOT/.gitignore"
    grep -q "*.pem" "$REPO_ROOT/.gitignore" || echo "*.pem" >> "$REPO_ROOT/.gitignore"
    grep -q ".env" "$REPO_ROOT/.gitignore" || echo ".env" >> "$REPO_ROOT/.gitignore"
fi

echo -e "${GREEN}✅ .gitignore security patterns updated${NC}"

# =================================
# Testing the setup
# =================================

echo ""
echo -e "${BLUE}🧪 Testing security hook setup...${NC}"

# Test the pre-commit hook
if [ -x "$HOOKS_DIR/pre-commit" ]; then
    echo "Testing pre-commit hook..."
    if "$HOOKS_DIR/pre-commit"; then
        echo -e "${GREEN}✅ Pre-commit hook test passed${NC}"
    else
        echo -e "${YELLOW}⚠️  Pre-commit hook test had warnings${NC}"
    fi
fi

echo ""
echo -e "${GREEN}🎉 Security hooks setup complete!${NC}"
echo ""
echo -e "${BLUE}📋 What's been configured:${NC}"
echo "  ✅ Pre-commit hook: Runs security scan before each commit"
if [ -x "$HOOKS_DIR/pre-push" ]; then
    echo "  ✅ Pre-push hook: Comprehensive checks before push"
fi
if [ -f "$REPO_ROOT/.gitmessage" ]; then
    echo "  ✅ Commit template: Security checklist in commit messages"
fi
echo "  ✅ .gitignore: Security-sensitive file patterns"
if git config --get commit.gpgsign &> /dev/null; then
    echo "  ✅ GPG signing: Commits will be signed"
fi
echo ""
echo -e "${BLUE}🚀 Usage:${NC}"
echo "  • Normal commits will automatically run security scans"
echo "  • To bypass (NOT recommended): git commit --no-verify"
echo "  • Manual scan: ./scripts/security-scan.sh"
echo "  • Specific scan: ./scripts/security-scan.sh secrets"
echo ""
echo -e "${YELLOW}⚠️  Remember:${NC}"
echo "  • Keep your secrets in Bitwarden, not in code"
echo "  • Review security warnings before committing"
echo "  • Update dependencies regularly"
echo "  • Use signed commits for sensitive changes" 