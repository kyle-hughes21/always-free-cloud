# Streamlining Verification Checklist

This document helps you verify that the project streamlining was successful and everything is working correctly.

## Quick Verification

Run these commands to verify the new structure:

```bash
# 1. Verify justfile works
just --list

# 2. Check syntax of all scripts
bash -n scripts/*.sh

# 3. Verify directory structure
ls -la scripts/ docs/ terragrunt/

# 4. Test a simple command
just help
```

If all of these work, you're good to go! ✅

---

## Detailed Verification

### 1. Root Directory Structure ✓

**Expected files in root**:
```bash
ls -1 | grep -E "^(justfile|README.md|CHANGELOG.md|STREAMLINING-SUMMARY.md)$"
```

**Should show**:
- ✅ `justfile`
- ✅ `README.md`
- ✅ `CHANGELOG.md`
- ✅ `STREAMLINING-SUMMARY.md`

**Should NOT be in root**:
- ❌ `deploy.sh`
- ❌ `retry-compute.sh`
- ❌ `fetch-secrets.sh`
- ❌ `setup-*.sh`
- ❌ `REGION-POLICY.md`
- ❌ `RETRY-GUIDE.md`
- ❌ `DEPLOYMENT-*.md`

### 2. Scripts Directory ✓

**Check scripts exist**:
```bash
ls -1 scripts/
```

**Should show**:
- ✅ `README.md`
- ✅ `deploy.sh`
- ✅ `retry-compute.sh`
- ✅ `fetch-secrets.sh`
- ✅ `setup-bitwarden-secrets.sh`
- ✅ `setup-cloudflare-tunnels.sh`
- ✅ `setup-grafana-cloud-secrets.sh`
- ✅ `validate-tofu-setup.sh`
- ✅ `security-scan.sh`
- ✅ `setup-pre-commit-hooks.sh`

**Check scripts are executable**:
```bash
ls -l scripts/*.sh | awk '{print $1, $9}'
```

All should have `x` permission (e.g., `-rwxr-xr-x`).

**Fix if needed**:
```bash
chmod +x scripts/*.sh
```

### 3. Documentation Structure ✓

**Check docs directory**:
```bash
ls -1 docs/
```

**Should show**:
- ✅ `README.md`
- ✅ `SETUP.md`
- ✅ `TROUBLESHOOTING.md`
- ✅ `REGION-POLICY.md`
- ✅ `RETRY-GUIDE.md`
- ✅ `MONITORING.md`
- ✅ `APPLICATIONS.md`
- ✅ `GITHUB-ACTIONS.md`
- ✅ `GCP-BACKEND-SETUP.md`
- ✅ `GCP-SETUP.md`
- ✅ `GRAFANA-CLOUD.md`
- ✅ `archive/` (directory)

**Check archive directory**:
```bash
ls -1 docs/archive/
```

**Should show**:
- ✅ `README.md`
- ✅ `DEPLOYMENT-COMPLETE-STATUS.md`
- ✅ `DEPLOYMENT-SUMMARY.md`
- ✅ `FINAL-DEPLOYMENT-STATUS.md`
- ✅ `VERIFICATION-COMPLETE.md`
- ✅ `GCP-QUICK-REFERENCE.txt`
- ✅ `CLEANUP_SUMMARY.txt`

### 4. Justfile Commands ✓

**Test justfile is valid**:
```bash
just --list
```

Should show all available commands without errors.

**Test help command**:
```bash
just help
```

Should display detailed help information.

**Test check-deps**:
```bash
just check-deps
```

Should check for tofu, terragrunt, and jq.

### 5. Script Path Verification ✓

**Test retry-compute.sh path handling**:
```bash
cd scripts/
bash -c "pwd; ls -la ../terragrunt/oci/compute_base/" 2>&1 | grep -E "(compute_base|No such file)"
cd ..
```

Should show `compute_base` directory exists (or appropriate error if not deployed yet).

**Test deploy.sh path handling**:
```bash
cd scripts/
bash -c "pwd; ls -la ../terragrunt/oci/" 2>&1 | grep -E "(terragrunt|oci)"
cd ..
```

Should show terragrunt/oci directory structure.

### 6. Documentation Links ✓

**Verify main README references**:
```bash
grep -E "(docs/|scripts/|justfile)" README.md
```

Should show references to new structure.

**Verify docs index**:
```bash
grep -E "(archive/|SETUP.md|TROUBLESHOOTING.md)" docs/README.md
```

Should show proper documentation structure.

### 7. Terragrunt Modules ✓

**Unchanged modules** (should still exist):
```bash
ls -d modules/oci/*/ terragrunt/oci/*/
```

Should show:
- `modules/oci/compute_base/`
- `modules/oci/k3s/`
- `modules/oci/minecraft_server/`
- `modules/oci/charts/`
- `modules/oci/network/`
- `modules/oci/storage/`
- `terragrunt/oci/compute_base/`
- `terragrunt/oci/k3s/`
- `terragrunt/oci/minecraft_server/`
- And others...

### 8. Functional Tests ✓

**Test script execution** (dry run):
```bash
# This should show syntax is valid
bash -n scripts/deploy.sh && echo "✅ deploy.sh syntax OK"
bash -n scripts/retry-compute.sh && echo "✅ retry-compute.sh syntax OK"
bash -n scripts/fetch-secrets.sh && echo "✅ fetch-secrets.sh syntax OK"
```

**Test justfile commands** (non-destructive):
```bash
just help              # Should show help
just check-deps        # Should check dependencies
just limits            # Should show free tier limits
just cost              # Should show $0.00
```

---

## Common Issues and Fixes

### Issue: `just: command not found`

**Fix**:
```bash
# macOS
brew install just

# Linux
# Check your distro's package manager
```

### Issue: Scripts not executable

**Fix**:
```bash
chmod +x scripts/*.sh
```

### Issue: `cd: No such file or directory` in scripts

**Verify you're in project root**:
```bash
pwd  # Should end in /always-free-cloud
ls justfile  # Should exist
```

**Scripts should be run from project root**:
```bash
# Correct
./scripts/deploy.sh

# Or use justfile
just deploy
```

### Issue: Old paths in automation/CI

**Update your automation** to use new paths:
- Old: `./deploy.sh` → New: `./scripts/deploy.sh` or `just deploy`
- Old: `./retry-compute.sh` → New: `./scripts/retry-compute.sh` or `just retry-compute`

### Issue: Documentation not found

**Check if moved to archive**:
```bash
ls docs/archive/
```

Most historical docs are now in `docs/archive/` and not needed for daily use.

---

## Verification Summary

If all checks pass, you should see:

✅ Justfile exists and works  
✅ All scripts in `scripts/` directory  
✅ Scripts are executable  
✅ Documentation organized in `docs/`  
✅ Historical docs in `docs/archive/`  
✅ Modules and terragrunt configs unchanged  
✅ All script syntax valid  
✅ Paths correctly handle scripts/ directory  

## Post-Verification

Once verified, you can:

1. **Start using justfile commands**:
   ```bash
   just deploy-oci
   just deploy-k3s
   just status
   ```

2. **Update any personal scripts/bookmarks** to use new paths

3. **Reference new documentation structure** in your workflow

4. **Archive this verification document** once you've confirmed everything works

---

**Verification Date**: _________________  
**Verified By**: _________________  
**Status**: ⬜ Pass ⬜ Fail  
**Notes**: _________________