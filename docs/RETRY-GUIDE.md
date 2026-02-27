# Compute Deployment Retry Guide

## Quick Start

### Option 1: Run the Retry Script (Recommended)

```bash
cd always-free-cloud
./retry-compute.sh
```

This will:
- ✅ Automatically retry every 5 minutes
- ✅ Show attempt number and timestamp
- ✅ Stop automatically when successful
- ✅ Handle all environment variables

**To stop**: Press `Ctrl+C`

### Option 2: Manual Retry Loop (One-liner)

```bash
cd always-free-cloud/terragrunt/oci/compute_base
source ../../.env
export GOOGLE_APPLICATION_CREDENTIALS="$HOME/.config/gcp/terraform-state-homelab.json"
export GCP_PROJECT_ID="homelab-482115"

while ! terragrunt apply -auto-approve; do
  echo "No capacity, retrying in 5 minutes..."
  sleep 300
done
```

### Option 3: Single Attempt (Manual)

```bash
cd always-free-cloud/terragrunt/oci/compute_base
source ../../.env
export GOOGLE_APPLICATION_CREDENTIALS="$HOME/.config/gcp/terraform-state-homelab.json"
export GCP_PROJECT_ID="homelab-482115"
terragrunt apply -auto-approve
```

## Best Times to Run

Based on OCI capacity patterns:

### Highest Success Rate
- **3:00 AM - 6:00 AM ET** (Early morning)
- **11:00 PM - 2:00 AM ET** (Late night)
- **Weekends** (Saturday/Sunday)

### Lower Success Rate
- Business hours (9 AM - 5 PM ET)
- Weekdays

## Running in Background

### Start in background (keeps running even if you logout):

```bash
cd always-free-cloud
nohup ./retry-compute.sh > compute-deploy.log 2>&1 &
```

### Check progress:
```bash
tail -f always-free-cloud/compute-deploy.log
```

### Stop background process:
```bash
# Find the process
ps aux | grep retry-compute

# Kill it (replace PID with actual process ID)
kill <PID>
```

## Using Screen (Recommended for long-running)

```bash
# Start a screen session
screen -S oci-deploy

# Run the script
cd always-free-cloud
./retry-compute.sh

# Detach from screen (script keeps running)
# Press: Ctrl+A then D

# Reattach later to check progress
screen -r oci-deploy

# Kill the screen session when done
screen -X -S oci-deploy quit
```

## Using tmux (Alternative)

```bash
# Start tmux session
tmux new -s oci-deploy

# Run the script
cd always-free-cloud
./retry-compute.sh

# Detach from tmux
# Press: Ctrl+B then D

# Reattach later
tmux attach -t oci-deploy

# Kill session when done
tmux kill-session -t oci-deploy
```

## Monitoring

### Watch for success:
```bash
watch -n 60 'oci compute instance list --compartment-id "$TF_VAR_compartment_id" --region us-ashburn-1'
```

### Check terraform state:
```bash
cd always-free-cloud/terragrunt/oci/compute_base
terragrunt state list
```

### Check OCI console:
https://cloud.oracle.com/compute/instances

## Troubleshooting

### Script won't start
```bash
# Make sure it's executable
chmod +x always-free-cloud/retry-compute.sh

# Check path
cd always-free-cloud
pwd
```

### Environment issues
```bash
# Verify credentials
source always-free-cloud/terragrunt/.env
echo $TF_VAR_region  # Should be us-ashburn-1
```

### Terragrunt errors
```bash
# Clean cache
rm -rf always-free-cloud/terragrunt/oci/compute_base/.terragrunt-cache

# Try again
./retry-compute.sh
```

## Expected Output

### While retrying:
```
════════════════════════════════════════════════════════════
Attempt #1 - Mon Dec 23 12:00:00 EST 2024
════════════════════════════════════════════════════════════
[Terraform output...]
❌ Deployment failed (likely no capacity)
⏰ Waiting 5 minutes before retry #2...
```

### When successful:
```
╔══════════════════════════════════════════════════════════╗
║              ✅ DEPLOYMENT SUCCESSFUL!                   ║
╚══════════════════════════════════════════════════════════╝

Compute instances deployed successfully!
```

## Tips

1. **Run overnight**: Start the script before going to bed
2. **Use screen/tmux**: Keeps running even if SSH disconnects
3. **Check mornings**: Often best time for capacity
4. **Be patient**: May take hours or days depending on demand
5. **Monitor logs**: Check progress periodically

## What Happens After Success

Once deployed, you can:

1. **Check instances**:
   ```bash
   cd always-free-cloud/terragrunt/oci/compute_base
   terragrunt output
   ```

2. **SSH to instance**:
   ```bash
   ssh ubuntu@<public-ip>
   ```

3. **Deploy workload** (K3s or Minecraft):
   ```bash
   cd always-free-cloud/terragrunt/oci/k3s
   terragrunt apply
   ```

## Summary

**Easiest method**: Run `./retry-compute.sh` from the `always-free-cloud` directory.

It will keep trying until OCI has capacity available! 🚀
