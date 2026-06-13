#!/usr/bin/env bash

# OCI Compute Retry Script
# This script will continuously retry deploying compute instances until successful

set -e

echo "╔══════════════════════════════════════════════════════════════╗"
echo "║         OCI Compute Deployment Retry Script                  ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo ""
echo "This script will retry compute deployment every 5 minutes"
echo "until OCI has capacity available in us-ashburn-1"
echo ""
echo "Press Ctrl+C to stop"
echo ""

# Change to compute_base directory (script is in scripts/, need to go up to project root first)
cd "$(dirname "$0")/../terragrunt/oci/compute_base"

# Source environment variables (optional - fetch-secrets.sh is the preferred method)
if [ -f "../../../.env" ]; then
    source ../../../.env
fi

# Set GCP credentials for state backend
export GOOGLE_APPLICATION_CREDENTIALS="$HOME/.config/gcp/terraform-state-homelab.json"
export GCP_PROJECT_ID="homelab-482115"

# Counter for attempts
attempt=1

while true; do
    echo "════════════════════════════════════════════════════════════"
    echo "Attempt #$attempt - $(date)"
    echo "════════════════════════════════════════════════════════════"

    if terragrunt apply -auto-approve; then
        echo ""
        echo "╔══════════════════════════════════════════════════════════╗"
        echo "║              ✅ DEPLOYMENT SUCCESSFUL!                   ║"
        echo "╚══════════════════════════════════════════════════════════╝"
        echo ""
        echo "Compute instances deployed successfully!"
        echo ""
        exit 0
    else
        echo ""
        echo "❌ Deployment failed (likely no capacity)"
        echo "⏰ Waiting 5 minutes before retry #$((attempt + 1))..."
        echo ""
        sleep 300  # Wait 5 minutes
        attempt=$((attempt + 1))
    fi
done
