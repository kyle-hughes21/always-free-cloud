#!/bin/bash
set -e

echo "=== Deploying Grafana Agent ==="

# Check dependencies
for cmd in kubectl helm bw jq; do
    if ! command -v $cmd &> /dev/null; then
        echo "❌ $cmd not found. Please install it first."
        exit 1
    fi
done

# Check if Bitwarden is unlocked
if ! bw unlock --check &> /dev/null; then
    echo "❌ Bitwarden is locked. Please unlock it first:"
    echo "  export BW_SESSION=\$(bw unlock --raw)"
    exit 1
fi

# Get secrets from Bitwarden
echo "📦 Fetching secrets from Bitwarden..."
if ! SECRETS=$(bw get item grafana-cloud 2>/dev/null); then
    echo "❌ No 'grafana-cloud' item found in Bitwarden."
    echo "Please run: ./setup-grafana-cloud-secrets.sh"
    exit 1
fi

# Extract credentials
PROM_URL=$(echo "$SECRETS" | jq -r '.fields[] | select(.name=="PROM_URL") | .value')
PROM_USER=$(echo "$SECRETS" | jq -r '.fields[] | select(.name=="PROM_USER") | .value')
PROM_PASS=$(echo "$SECRETS" | jq -r '.fields[] | select(.name=="PROM_PASS") | .value')
LOKI_URL=$(echo "$SECRETS" | jq -r '.fields[] | select(.name=="LOKI_URL") | .value')
LOKI_USER=$(echo "$SECRETS" | jq -r '.fields[] | select(.name=="LOKI_USER") | .value')
LOKI_PASS=$(echo "$SECRETS" | jq -r '.fields[] | select(.name=="LOKI_PASS") | .value')

# Validate
if [[ -z "$PROM_URL" || -z "$LOKI_URL" ]]; then
    echo "❌ Missing required credentials in Bitwarden"
    exit 1
fi

echo "✅ Secrets fetched"

# Create namespace
echo "📁 Creating namespace..."
kubectl create namespace grafana-agent --dry-run=client -o yaml | kubectl apply -f -

# Create secret
echo "🔒 Creating Kubernetes secret..."
kubectl create secret generic grafana-cloud-credentials \
  --namespace grafana-agent \
  --from-literal=prom-url="$PROM_URL" \
  --from-literal=prom-user="$PROM_USER" \
  --from-literal=prom-pass="$PROM_PASS" \
  --from-literal=loki-url="$LOKI_URL" \
  --from-literal=loki-user="$LOKI_USER" \
  --from-literal=loki-pass="$LOKI_PASS" \
  --dry-run=client -o yaml | kubectl apply -f -

# Add Grafana helm repo
echo "📚 Adding Helm repository..."
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update

# Check values file
if [[ ! -f "grafana-agent-values.yaml" ]]; then
    echo "❌ grafana-agent-values.yaml not found"
    echo "Please ensure you're in: modules/oci/k3s/helm-charts/"
    exit 1
fi

# Deploy
echo "🚀 Deploying Grafana Agent..."
helm upgrade --install grafana-agent grafana/grafana-agent \
  --namespace grafana-agent \
  --values grafana-agent-values.yaml \
  --wait

echo ""
echo "✅ Grafana Agent deployed successfully!"
echo ""
echo "📊 Check status:"
echo "  kubectl get pods -n grafana-agent"
echo ""
echo "📋 View logs:"
echo "  kubectl logs -n grafana-agent -l app.kubernetes.io/name=grafana-agent -f"
echo ""
GRAFANA_INSTANCE=$(echo "$SECRETS" | jq -r '.fields[] | select(.name=="GRAFANA_INSTANCE") | .value')
if [[ -n "$GRAFANA_INSTANCE" ]]; then
    echo "🌐 Access Grafana Cloud:"
    echo "  https://${GRAFANA_INSTANCE}.grafana.net"
fi
echo ""
echo "⏰ Data should appear within 1-2 minutes"
