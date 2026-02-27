# CI/CD Automation

GitHub Actions workflows for automated infrastructure management.

## Workflows

**Infrastructure CI/CD** (`.github/workflows/infrastructure-cicd.yml`):
- Drift detection on schedule (daily)
- Security scanning on all changes
- Automated deployment with approval gates
- Multi-environment support

## Required GitHub Secrets

Add these to your repository (Settings → Secrets and variables → Actions):

### Bitwarden Authentication
```
BW_CLIENTID              # Bitwarden API client ID
BW_CLIENTSECRET         # Bitwarden API client secret  
BW_MASTER_PASSWORD      # Bitwarden vault master password
```

### Oracle Cloud Infrastructure
```
OCI_USER_OCID           # Oracle Cloud user OCID
OCI_TENANCY_OCID        # Oracle Cloud tenancy OCID
OCI_FINGERPRINT         # API key fingerprint
OCI_REGION              # Oracle Cloud region (e.g., us-ashburn-1)
OCI_PRIVATE_KEY         # API private key (PEM format)
```

### Google Cloud (Optional - for monitoring)
```
GCP_SA_KEY              # Service account JSON key
GCP_PROJECT_ID          # Google Cloud project ID
```

## Workflow Features

**Security Scanning**:
- Secrets detection with gitleaks
- Infrastructure security with trivy
- Policy validation with conftest
- Dependency vulnerability scanning

**Drift Detection**:
- Daily infrastructure state validation
- Automatic alerts on configuration drift
- Plan-only execution for safety

**Deployment Automation**:
- Environment-specific deployments
- Manual approval gates for production
- Rollback capabilities
- Post-deployment validation

## Manual Triggers

**Deploy Infrastructure**:
```bash
# Trigger via GitHub CLI
gh workflow run "Infrastructure CI/CD" \
  --ref main \
  -f environment=production \
  -f action=apply

# Or via GitHub web interface:
# Actions → Infrastructure CI/CD → Run workflow
```

**Security Scan**:
```bash
# Triggered automatically on all PRs
# Or manually via Actions tab
```

## Local Development

**Pre-commit Hooks**:
```bash
# Set up security scanning hooks
./scripts/setup-pre-commit-hooks.sh

# Manual security scan
./scripts/security-scan.sh
```

**Validate Setup**:
```bash
# Check tools and configuration
./validate-tofu-setup.sh

# Test credential access
source ./fetch-secrets.sh && echo "Credentials OK"
```

## Troubleshooting

**Authentication Issues**:
- Verify Bitwarden secrets are correct
- Check Oracle Cloud API key permissions
- Validate GCP service account has required roles

**Deployment Failures**:
- Review workflow logs in GitHub Actions
- Check infrastructure resource limits
- Verify network connectivity between clouds

**Security Scan Failures**:
- Review reported vulnerabilities
- Update dependencies if needed
- Add exceptions to `.gitleaks.toml` if necessary 