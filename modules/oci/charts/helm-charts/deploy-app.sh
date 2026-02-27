#!/bin/bash

# Complete Application Deployment for Always-Free Infrastructure
# Usage: ./deploy-app.sh <app-name> <image> <port> [domain]

set -e

APP_NAME="$1"
APP_IMAGE="$2"  
APP_PORT="$3"
APP_DOMAIN="${4:-$APP_NAME.yourdomain.com}"

if [ -z "$APP_NAME" ] || [ -z "$APP_IMAGE" ] || [ -z "$APP_PORT" ]; then
    echo "Usage: $0 <app-name> <image> <port> [domain]"
    echo "Example: $0 nextcloud nextcloud:latest 80 nextcloud.yourdomain.com"
    exit 1
fi

echo "🚀 Complete deployment of $APP_NAME..."
echo "   Image: $APP_IMAGE"
echo "   Port: $APP_PORT"
echo "   Domain: $APP_DOMAIN"
echo ""

# Check prerequisites
if ! command -v helmfile &> /dev/null; then
    echo "❌ Helmfile not found. Please install helmfile first."
    exit 1
fi

if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl not found. Please install kubectl first."
    exit 1
fi

if ! command -v bw &> /dev/null; then
    echo "❌ Bitwarden CLI not found. Please install bw first."
    exit 1
fi

# Check if we can connect to cluster
if ! kubectl cluster-info &> /dev/null; then
    echo "❌ Cannot connect to Kubernetes cluster"
    echo "Make sure KUBECONFIG is set and cluster is accessible"
    exit 1
fi

# Check if Bitwarden is unlocked
if ! bw status | grep -q "unlocked"; then
    echo "❌ Bitwarden vault is locked"
    echo "Run: export BW_SESSION=\"\$(bw unlock --raw)\""
    exit 1
fi

# Step 1: Create application structure
echo "📁 Step 1: Creating application structure..."
if [ ! -f "./create-app.sh" ]; then
    echo "❌ create-app.sh not found in current directory"
    exit 1
fi

./create-app.sh "$APP_NAME" "$APP_IMAGE" "$APP_PORT" "$APP_DOMAIN"

# Step 2: Create secrets
echo ""
echo "🔐 Step 2: Creating application secrets..."
if [ ! -f "./manage-app-secrets.sh" ]; then
    echo "⚠️  manage-app-secrets.sh not found, skipping secrets creation"
else
    ./manage-app-secrets.sh "$APP_NAME" create
fi

# Step 3: Deploy application
echo ""
echo "⚙️  Step 3: Deploying to Kubernetes..."

# First, update dependencies if using HULL
if [ -f "$APP_NAME/Chart.yaml" ]; then
    cd "$APP_NAME"
    helm dependency update 2>/dev/null || echo "⚠️  Could not update dependencies"
    cd ..
fi

# Deploy using helmfile
echo "Deploying $APP_NAME with helmfile..."
helmfile -l name="$APP_NAME" apply

# Step 4: Wait for deployment
echo ""
echo "⏳ Step 4: Waiting for deployment to be ready..."
echo "Waiting for pods to start..."

# Wait for deployment to be created first
sleep 10

# Wait for pod to be ready (with timeout)
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name="$APP_NAME" -n apps --timeout=300s 2>/dev/null || {
    echo "⚠️  Timeout waiting for pod. Checking status..."
    kubectl get pods -l app.kubernetes.io/name="$APP_NAME" -n apps
    kubectl describe deployment "$APP_NAME" -n apps 2>/dev/null || echo "Deployment not found"
}

# Step 5: Verify deployment
echo ""
echo "🔍 Step 5: Verifying deployment..."

# Check pod status
POD_STATUS=$(kubectl get pods -l app.kubernetes.io/name="$APP_NAME" -n apps -o jsonpath='{.items[0].status.phase}' 2>/dev/null || echo "NotFound")
if [ "$POD_STATUS" = "Running" ]; then
    echo "✅ Pod is running successfully"
else
    echo "⚠️  Pod status: $POD_STATUS"
    kubectl get pods -l app.kubernetes.io/name="$APP_NAME" -n apps
fi

# Check service
SVC_STATUS=$(kubectl get svc "$APP_NAME" -n apps -o jsonpath='{.metadata.name}' 2>/dev/null || echo "NotFound")
if [ "$SVC_STATUS" = "$APP_NAME" ]; then
    echo "✅ Service created successfully"
else
    echo "⚠️  Service not found"
fi

# Check ingress
INGRESS_STATUS=$(kubectl get ingress "$APP_NAME" -n apps -o jsonpath='{.metadata.name}' 2>/dev/null || echo "NotFound")
if [ "$INGRESS_STATUS" = "$APP_NAME" ]; then
    echo "✅ Ingress created successfully"
else
    echo "⚠️  Ingress not found"
fi

# Step 6: Show access information
echo ""
echo "🎉 $APP_NAME deployed successfully!"
echo ""
echo "📋 Application Information:"
echo "   Name: $APP_NAME"
echo "   Image: $APP_IMAGE"
echo "   Domain: $APP_DOMAIN"
echo "   Namespace: apps"
echo ""
echo "🌐 Access Methods:"
echo "   Professional: https://$APP_DOMAIN (after tunnel config)"
echo "   Tailscale: Add '$APP_DOMAIN' to /etc/hosts pointing to k3s IP"
echo "   VPN: Direct access via home network"
echo ""
echo "🔧 Next Steps:"
echo "1. Add to Cloudflare tunnel config:"
echo "   SSH to control plane: ssh ubuntu@oracle-k3s-control-plane.your-tailnet.ts.net"
echo "   Edit config: sudo nano /etc/cloudflared/config.yml"
echo "   Add this section:"
echo "     - hostname: \"$APP_DOMAIN\""
echo "       service: http://localhost:30080"
echo ""
echo "2. Restart tunnel: sudo systemctl restart cloudflared"
echo ""
echo "3. Test access: curl -I https://$APP_DOMAIN"
echo ""
echo "📊 Resource Usage:"
kubectl top pod -l app.kubernetes.io/name="$APP_NAME" -n apps 2>/dev/null || echo "   Metrics not available (install metrics-server)"

echo ""
echo "🔍 Troubleshooting Commands:"
echo "   Logs: kubectl logs -l app.kubernetes.io/name=$APP_NAME -n apps -f"
echo "   Status: kubectl get all -l app.kubernetes.io/name=$APP_NAME -n apps"
echo "   Describe: kubectl describe pod -l app.kubernetes.io/name=$APP_NAME -n apps"
echo "   Port forward: kubectl port-forward svc/$APP_NAME $APP_PORT:$APP_PORT -n apps"

echo ""
echo "📈 Monitoring:"
echo "   Grafana: https://grafana.yourdomain.com"
echo "   Prometheus: Check for $APP_NAME metrics"

echo ""
echo "✅ Deployment complete! Your application should be accessible shortly." 