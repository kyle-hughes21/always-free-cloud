#!/usr/bin/env bash
# Install k3s on OCI compute_base instances using k3sup.
#
# Reads compute_base terragrunt outputs to discover the primary node and
# any workers, runs `k3sup install` on the primary, then `k3sup join` on
# each worker. Writes a kubeconfig to ~/.kube/oci-config with the public
# IP of the primary substituted as the server URL.
#
# Re-running is safe: k3s's install script no-ops if k3s is already on
# that node; k3sup join on an already-joined worker is also a no-op.
#
# Prerequisites:
#   - k3sup binary in PATH (https://github.com/alexellis/k3sup)
#   - SSH access to the instances as `ubuntu` with the key at
#     $TF_VAR_private_key_path (sourced from fetch-secrets.sh)
#   - compute_base has been applied (this script reads its outputs)

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
COMPUTE_DIR="${REPO_ROOT}/terragrunt/oci/compute_base"
KUBECONFIG_PATH="${KUBECONFIG_PATH:-${HOME}/.kube/oci-config}"
CONTEXT_NAME="${CONTEXT_NAME:-oci-k3s}"

RED=$'\033[0;31m'
GREEN=$'\033[0;32m'
YELLOW=$'\033[1;33m'
BLUE=$'\033[0;34m'
NC=$'\033[0m'

log()  { printf '%b%s%b\n' "$BLUE"   "$*" "$NC"; }
warn() { printf '%b%s%b\n' "$YELLOW" "$*" "$NC"; }
ok()   { printf '%b%s%b\n' "$GREEN"  "$*" "$NC"; }
err()  { printf '%b%s%b\n' "$RED"    "$*" "$NC" >&2; }

# --- Prereqs ---
for cmd in k3sup terragrunt jq ssh; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    err "Missing required command: $cmd"
    case "$cmd" in
      k3sup) echo "  Install: curl -sLS https://get.k3sup.dev | sh" ;;
    esac
    exit 1
  fi
done

if [[ -z "${TF_VAR_private_key_path:-}" ]]; then
  err "TF_VAR_private_key_path not set. Run: just fetch-secrets"
  exit 1
fi

SSH_KEY="${TF_VAR_private_key_path/#~/$HOME}"
if [[ ! -f "$SSH_KEY" ]]; then
  err "SSH key not readable: $SSH_KEY"
  exit 1
fi

# --- Read compute_base outputs ---
log "Reading compute_base outputs..."
pushd "$COMPUTE_DIR" >/dev/null
OUTPUTS=$(terragrunt output -json 2>/dev/null) || {
  err "Failed to read compute_base outputs. Has it been applied?"
  popd >/dev/null
  exit 1
}
popd >/dev/null

PRIMARY_PUBLIC_IP=$(jq -r '.primary_public_ip.value // empty' <<<"$OUTPUTS")
PRIMARY_PRIVATE_IP=$(jq -r '.primary_private_ip.value // empty' <<<"$OUTPUTS")
PRIMARY_INSTANCE_ID=$(jq -r '.primary_instance_id.value // empty' <<<"$OUTPUTS")
WORKER_PUBLIC_IPS=($(jq -r '.instance_public_ips.value[1:][]?' <<<"$OUTPUTS"))
WORKER_INSTANCE_IDS=($(jq -r '.instance_ids.value[1:][]?' <<<"$OUTPUTS"))

if [[ -z "$PRIMARY_PUBLIC_IP" || -z "$PRIMARY_PRIVATE_IP" ]]; then
  err "compute_base did not emit primary IPs. Did it apply successfully?"
  exit 1
fi

log "Primary node:  $PRIMARY_PUBLIC_IP (private $PRIMARY_PRIVATE_IP)"
log "Worker nodes:  ${#WORKER_PUBLIC_IPS[@]}"

# --- K3s server install ---
# --disable traefik:    we install ingress-nginx via the charts module
# --disable servicelb:  cloudflared handles ingress; no LoadBalancer needed
# --kubelet-arg cloud-provider=external + --provider-id:
#                       required by oracle/oci-cloud-controller-manager,
#                       which provides the oci-bv storage class
mkdir -p "$(dirname "$KUBECONFIG_PATH")"

log "Installing k3s on primary..."
k3sup install \
  --ip            "$PRIMARY_PUBLIC_IP" \
  --user          ubuntu \
  --ssh-key       "$SSH_KEY" \
  --context       "$CONTEXT_NAME" \
  --local-path    "$KUBECONFIG_PATH" \
  --k3s-extra-args "--disable traefik --disable servicelb --write-kubeconfig-mode 644 --node-ip ${PRIMARY_PRIVATE_IP} --advertise-address ${PRIMARY_PRIVATE_IP} --kubelet-arg=cloud-provider=external --kubelet-arg=provider-id=${PRIMARY_INSTANCE_ID}"

ok "Server installed. Kubeconfig: $KUBECONFIG_PATH (context: $CONTEXT_NAME)"

# --- Worker joins ---
for i in "${!WORKER_PUBLIC_IPS[@]}"; do
  worker_ip="${WORKER_PUBLIC_IPS[$i]}"
  worker_id="${WORKER_INSTANCE_IDS[$i]}"
  log "Joining worker $((i + 1))/${#WORKER_PUBLIC_IPS[@]}: $worker_ip"
  k3sup join \
    --ip            "$worker_ip" \
    --user          ubuntu \
    --ssh-key       "$SSH_KEY" \
    --server-ip     "$PRIMARY_PUBLIC_IP" \
    --server-user   ubuntu \
    --server-ssh-key "$SSH_KEY" \
    --k3s-extra-args "--node-ip ${worker_ip} --kubelet-arg=cloud-provider=external --kubelet-arg=provider-id=${worker_id}"
done

# --- Smoke test ---
log "Verifying cluster..."
if KUBECONFIG="$KUBECONFIG_PATH" kubectl --context "$CONTEXT_NAME" get nodes 2>/dev/null; then
  ok "Cluster is up."
else
  warn "kubectl call failed — kubeconfig is at $KUBECONFIG_PATH; check connectivity."
fi

cat <<EOF

${GREEN}Next steps:${NC}
  export KUBECONFIG="$KUBECONFIG_PATH"
  kubectl get nodes

  # Then deploy charts:
  cd terragrunt/oci/charts && terragrunt apply
EOF
