# Troubleshooting Guide

Common issues and solutions for always-free-cloud infrastructure.

## Table of Contents

- [Setup and Deployment](#setup-and-deployment)
- [Authentication Issues](#authentication-issues)
- [Network and Connectivity](#network-and-connectivity)
- [Kubernetes and Applications](#kubernetes-and-applications)
- [Monitoring](#monitoring)
- [GitHub Actions](#github-actions)

## Setup and Deployment

### Tool Installation Fails

**Issue**: Can't install tofuenv or tgenv

**Solutions**:

```bash
# macOS with Homebrew
brew install tofuenv tgenv

# Manual installation (Linux/macOS)
git clone https://github.com/tofuutils/tofuenv.git ~/.tofuenv
echo 'export PATH="$HOME/.tofuenv/bin:$PATH"' >> ~/.bashrc

git clone https://github.com/cunymatthieu/tgenv.git ~/.tgenv
echo 'export PATH="$HOME/.tgenv/bin:$PATH"' >> ~/.bashrc

# Verify installation
tofu version
terragrunt --version
```

### Bitwarden Login Fails

**Issue**: `bw login` fails or session expires

**Solutions**:

```bash
# Check status
bw status

# Login and export session
export BW_SESSION=$(bw login --raw)

# Or unlock existing session
export BW_SESSION=$(bw unlock --raw)

# Verify it works
bw list items | jq '.[0].name'
```

### Credential Fetch Fails

**Issue**: `./fetch-secrets.sh` can't find credentials

**Solutions**:

1. **Check Bitwarden is unlocked**:
   ```bash
   bw unlock --check || export BW_SESSION=$(bw unlock --raw)
   ```

2. **Verify credentials exist**:
   ```bash
   bw list items | jq '.[] | select(.name | contains("oracle")) | .name'
   ```

3. **Re-run setup**:
   ```bash
   ./setup-bitwarden-secrets.sh
   ```

### Deployment Fails

**Issue**: `./deploy.sh` or terragrunt apply fails

**Common causes**:

1. **Oracle Cloud limits exceeded**:
   ```bash
   # Check your limits in Oracle Cloud Console
   # Identity & Security → Limits, Quotas and Usage
   ```

2. **Invalid credentials**:
   ```bash
   # Validate setup
   ./validate-tofu-setup.sh
   
   # Re-fetch secrets
   source ./fetch-secrets.sh
   ```

3. **Resource conflicts**:
   ```bash
   # Check existing resources
   cd terragrunt/oci
   terragrunt plan
   
   # Remove stuck resources if needed
   terragrunt destroy
   ```

## Authentication Issues

### Oracle Cloud API Errors

**Issue**: Authentication errors with OCI

**Solutions**:

1. **Verify API key**:
   ```bash
   # Check fingerprint matches
   cat ~/.oci/config
   
   # Or check in Oracle Cloud Console
   # Identity & Security → Users → Your User → API Keys
   ```

2. **Regenerate API key**:
   - Oracle Cloud Console → Identity & Security → Users
   - Your User → API Keys → Add API Key
   - Update in Bitwarden via `./setup-bitwarden-secrets.sh`

3. **Check permissions**:
   - Ensure your user has Administrator role
   - Or at least: Manage all-resources in tenancy

### Cloudflare API Errors

**Issue**: Can't update DNS or tunnel configuration

**Solutions**:

1. **Verify API token**:
   ```bash
   # Test token
   curl -X GET "https://api.cloudflare.com/client/v4/user/tokens/verify" \
     -H "Authorization: Bearer YOUR_TOKEN"
   ```

2. **Check token permissions**:
   - Cloudflare Dashboard → My Profile → API Tokens
   - Required permissions:
     - Zone:DNS:Edit
     - Zone:Zone Settings:Read
     - Account:Cloudflare Tunnel:Edit

3. **Regenerate token**:
   - Create new token with correct permissions
   - Update in Bitwarden

### Tailscale Connection Issues

**Issue**: Can't connect to resources via Tailscale

**Solutions**:

1. **Check Tailscale status**:
   ```bash
   tailscale status
   ```

2. **Verify auth key**:
   - Go to https://login.tailscale.com/admin/settings/keys
   - Generate new auth key (reusable, no expiry)
   - Update in infrastructure

3. **Test connectivity**:
   ```bash
   tailscale ping <resource-name>
   ```

## Network and Connectivity

### Can't Access Applications

**Issue**: `https://app.yourdomain.com` times out or doesn't resolve

**Check DNS**:
```bash
dig app.yourdomain.com
nslookup app.yourdomain.com
```

**Solutions**:

1. **Verify Cloudflare DNS**:
   - Check A record points to your origin
   - Verify proxy status (orange cloud)

2. **Check Cloudflare Tunnel**:
   ```bash
   # SSH to Oracle Cloud instance
   ssh -i ~/.ssh/id_oci ubuntu@<tailscale-ip>
   
   # Check tunnel status
   sudo systemctl status cloudflared
   ```

3. **Verify Ingress**:
   ```bash
   kubectl get ingress
   kubectl describe ingress <app-name>
   ```

### SSL Certificate Errors

**Issue**: Browser shows SSL warning

**Solutions**:

1. **Check cert-manager**:
   ```bash
   kubectl get certificates
   kubectl describe certificate <domain>
   ```

2. **Check certificate status**:
   ```bash
   kubectl get certificate -o json | \
     jq '.items[] | {name: .metadata.name, ready: .status.conditions[0].status}'
   ```

3. **Force renewal**:
   ```bash
   kubectl delete certificate <domain>
   # Wait for cert-manager to recreate it
   ```

### Cloudflare Tunnel Down

**Issue**: Can't reach any services

**Check tunnel**:
```bash
# SSH to instance
ssh -i ~/.ssh/id_oci ubuntu@<tailscale-ip>

# Check service
sudo systemctl status cloudflared
sudo journalctl -u cloudflared -n 50
```

**Restart tunnel**:
```bash
sudo systemctl restart cloudflared
```

**Verify configuration**:
```bash
cat ~/.cloudflared/config.yml
```

## Kubernetes and Applications

### Pod Won't Start

**Check pod status**:
```bash
kubectl get pods -A
kubectl describe pod <pod-name> -n <namespace>
```

**Common issues**:

1. **Image pull errors**:
   ```bash
   # Check image name
   kubectl get pod <pod-name> -o json | jq '.spec.containers[].image'
   ```

2. **Resource limits**:
   ```bash
   # Check node resources
   kubectl top nodes
   kubectl describe node
   ```

3. **Configuration errors**:
   ```bash
   # Check logs
   kubectl logs <pod-name>
   
   # Check previous logs if crashed
   kubectl logs <pod-name> --previous
   ```

### Application Not Accessible

**Issue**: Pod running but can't access via domain

**Check service**:
```bash
kubectl get svc
kubectl describe svc <service-name>
```

**Check ingress**:
```bash
kubectl get ingress
kubectl describe ingress <ingress-name>
```

**Test from within cluster**:
```bash
kubectl run -it --rm debug --image=curlimages/curl --restart=Never -- sh
# Then inside pod:
curl http://<service-name>.<namespace>.svc.cluster.local
```

### Database Connection Issues

**Issue**: Can't connect to PostgreSQL

**Check database pod**:
```bash
kubectl get pods -l app=postgresql
kubectl logs -l app=postgresql
```

**Get credentials**:
```bash
kubectl get secret postgresql -o jsonpath='{.data.postgres-password}' | base64 -d
```

**Test connection**:
```bash
kubectl run -it --rm psql --image=postgres:15 --restart=Never -- \
  psql -h postgresql -U postgres
```

### Helm Deployment Fails

**Check Helm releases**:
```bash
helm list -A
helm status <release-name>
```

**Debug failed deployment**:
```bash
helm get manifest <release-name> | kubectl apply --dry-run=client -f -
```

**Rollback if needed**:
```bash
helm rollback <release-name>
```

## Monitoring

### Grafana Agent Not Sending Metrics

**Check agent status**:
```bash
kubectl get pods -n grafana-agent
kubectl logs -n grafana-agent -l app.kubernetes.io/name=grafana-agent
```

**Verify credentials**:
```bash
kubectl get secret grafana-cloud-credentials -n grafana-agent -o yaml
```

**Test connectivity**:
```bash
kubectl exec -n grafana-agent -it <pod-name> -- sh
# Test Prometheus endpoint
curl -u "$PROM_USER:$PROM_PASS" "$PROM_URL"
```

**Restart agent**:
```bash
kubectl rollout restart daemonset/grafana-agent -n grafana-agent
```

### Metrics Not Appearing for Application

**Check annotations**:
```bash
kubectl get pods -o yaml | grep -A 5 "prometheus.io"
```

**Add annotations if missing**:
```bash
kubectl patch deployment <app-name> -p '{
  "spec": {
    "template": {
      "metadata": {
        "annotations": {
          "prometheus.io/scrape": "true",
          "prometheus.io/port": "<port>"
        }
      }
    }
  }
}'
```

**Verify metrics endpoint**:
```bash
kubectl port-forward pod/<pod-name> 8080:8080
curl http://localhost:8080/metrics
```

## GitHub Actions

### Workflow Fails to Authenticate

**Issue**: GitHub Actions can't access Bitwarden or cloud providers

**Check secrets**:
1. Go to repository Settings → Secrets and variables → Actions
2. Verify all required secrets exist:
   - `BW_CLIENTID`
   - `BW_CLIENTSECRET`
   - `BW_MASTER_PASSWORD`
   - `OCI_USER_OCID`
   - `OCI_TENANCY_OCID`
   - `OCI_FINGERPRINT`
   - `OCI_PRIVATE_KEY`

**Test locally**:
```bash
# Simulate GitHub Actions environment
export BW_CLIENTID="..."
export BW_CLIENTSECRET="..."
export BW_MASTER_PASSWORD="..."

bw login --apikey
source ./fetch-secrets.sh
```

### Deployment from GitHub Fails

**Check workflow logs**:
1. Go to Actions tab
2. Click on failed workflow
3. Review step-by-step logs

**Common issues**:

1. **Resource locks**:
   - Another deployment in progress
   - Wait and retry

2. **State file conflicts**:
   - Check Terraform state location
   - Ensure no concurrent modifications

3. **Permission errors**:
   - Verify GitHub Actions has correct cloud permissions
   - Check service account roles

### Security Scan Failures

**Issue**: Gitleaks or Trivy finds issues

**Review findings**:
```bash
# Local security scan
./scripts/security-scan.sh

# Check specific file
git show <commit>:<file>
```

**Fix secrets in history**:
```bash
# Use BFG Repo-Cleaner or git-filter-repo
# See: https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository
```

**Add false positive to ignore**:
```bash
# Edit .gitleaks.toml to add allowlist
```

## General Debugging

### Check Infrastructure Status

```bash
# Terraform/Terragrunt status
cd terragrunt/oci
terragrunt plan

# Kubernetes cluster
kubectl cluster-info
kubectl get nodes
kubectl get all -A

# Resource usage
kubectl top nodes
kubectl top pods -A
```

### View Logs

**Kubernetes logs**:
```bash
# Application logs
kubectl logs -l app=<app-name> -f

# Previous logs if crashed
kubectl logs <pod-name> --previous

# All containers in pod
kubectl logs <pod-name> --all-containers
```

**System logs** (SSH to Oracle Cloud):
```bash
# Cloudflare Tunnel
sudo journalctl -u cloudflared -f

# System logs
sudo journalctl -xe

# Kubelet logs
sudo journalctl -u kubelet -f
```

### Reset Everything

If things are really broken:

```bash
# 1. Destroy infrastructure
cd terragrunt/oci
terragrunt destroy --terragrunt-working-dir .

# 2. Clean local state
rm -rf .terragrunt-cache .terraform*

# 3. Re-deploy
source ../fetch-secrets.sh
cd ../../
./deploy.sh
```

## Getting Help

**Check documentation**:
- [Setup Guide](SETUP.md)
- [Applications](APPLICATIONS.md)
- [Monitoring](MONITORING.md)

**Community support**:
- [Kubernetes Slack](https://kubernetes.slack.com/)
- [Grafana Community](https://community.grafana.com/)
- [Oracle Cloud Forums](https://community.oracle.com/)

**Debug systematically**:
1. Check logs first
2. Verify credentials
3. Test connectivity
4. Search for specific error messages
5. Try on fresh environment if possible
