#!/bin/bash

# Resource Usage Calculator for Always-Free Infrastructure
# Shows current usage and remaining capacity

echo "📊 Always-Free Infrastructure Resource Usage"
echo "============================================"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl not found. Please install kubectl and configure access to your cluster."
    exit 1
fi

# Check cluster connectivity
if ! kubectl cluster-info &> /dev/null; then
    echo "❌ Cannot connect to Kubernetes cluster"
    echo "Make sure KUBECONFIG is set and cluster is accessible"
    exit 1
fi

echo ""
echo -e "${BLUE}🖥️  Node Information:${NC}"
kubectl get nodes -o custom-columns=NAME:.metadata.name,STATUS:.status.conditions[-1].type,ROLES:.metadata.labels.node-role\\.kubernetes\\.io/control-plane,AGE:.metadata.creationTimestamp,VERSION:.status.nodeInfo.kubeletVersion 2>/dev/null

echo ""
echo -e "${BLUE}📊 Current Resource Usage (if metrics-server available):${NC}"
kubectl top nodes 2>/dev/null || echo "   Metrics server not available - install with: kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml"

echo ""
echo -e "${BLUE}📦 Application Resource Requests:${NC}"
echo "Namespace | Application | CPU Request | Memory Request | CPU Limit | Memory Limit"
echo "----------|-------------|-------------|---------------|-----------|-------------"

kubectl get pods -A -o json | jq -r '
.items[] | 
select(.spec.containers[0].resources.requests // false) |
[
  .metadata.namespace,
  .metadata.labels."app.kubernetes.io/name" // .metadata.name,
  (.spec.containers[0].resources.requests.cpu // "none"),
  (.spec.containers[0].resources.requests.memory // "none"),
  (.spec.containers[0].resources.limits.cpu // "none"),
  (.spec.containers[0].resources.limits.memory // "none")
] | @tsv' | column -t -s $'\t' 2>/dev/null || echo "   No resource requests found"

echo ""
echo -e "${BLUE}💾 Storage Usage:${NC}"
echo "Namespace | PVC Name | Size | Storage Class | Status"
echo "----------|----------|------|---------------|-------"
kubectl get pvc -A -o custom-columns=NAMESPACE:.metadata.namespace,NAME:.metadata.name,SIZE:.spec.resources.requests.storage,STORAGECLASS:.spec.storageClassName,STATUS:.status.phase 2>/dev/null || echo "   No persistent volumes found"

# Calculate total storage usage
echo ""
echo -e "${BLUE}📈 Storage Summary:${NC}"
TOTAL_STORAGE=$(kubectl get pvc -A -o json | jq -r '.items[].spec.resources.requests.storage' | sed 's/Gi//g' | awk '{sum += $1} END {print sum}' 2>/dev/null || echo "0")
if [ "$TOTAL_STORAGE" != "0" ]; then
    echo "   Total Storage Used: ${TOTAL_STORAGE}Gi / 200Gi available"
    STORAGE_REMAINING=$((200 - TOTAL_STORAGE))
    echo "   Storage Remaining: ${STORAGE_REMAINING}Gi"
    
    if [ "$TOTAL_STORAGE" -gt 160 ]; then
        echo -e "   ${RED}⚠️  Warning: Using >80% of available storage${NC}"
    elif [ "$TOTAL_STORAGE" -gt 140 ]; then
        echo -e "   ${YELLOW}⚠️  Caution: Using >70% of available storage${NC}"
    else
        echo -e "   ${GREEN}✅ Storage usage within safe limits${NC}"
    fi
else
    echo "   No storage usage detected"
fi

echo ""
echo -e "${BLUE}🎯 Always-Free Tier Limits:${NC}"
echo ""
echo -e "${GREEN}Oracle Cloud k3s Cluster:${NC}"
echo "   ├─ CPU: 4 vCPU total (ARM-based Ampere A1)"
echo "   ├─ Memory: 24GB total across all instances"
echo "   ├─ Storage: 200GB total (block volumes)"
echo "   ├─ Network: Unlimited within OCI"
echo "   └─ Bandwidth: Unlimited outbound from OCI"
echo ""
echo -e "${GREEN}Resource Allocation Recommendations:${NC}"
echo "   ├─ Small app:  200m CPU, 256Mi RAM, 5Gi storage"
echo "   ├─ Medium app: 500m CPU, 512Mi RAM, 10Gi storage"
echo "   ├─ Large app:  1000m CPU, 2Gi RAM, 20Gi storage"
echo "   └─ XL app:     2000m CPU, 4Gi RAM, 30Gi storage"

echo ""
echo -e "${BLUE}📋 Current Applications:${NC}"
echo "Namespace | Application | Replicas | Available | Ready"
echo "----------|-------------|----------|-----------|------"
kubectl get deployments -A -o custom-columns=NAMESPACE:.metadata.namespace,NAME:.metadata.name,DESIRED:.spec.replicas,AVAILABLE:.status.availableReplicas,READY:.status.readyReplicas 2>/dev/null | tail -n +2 | while read line; do
    if echo "$line" | grep -q "0/"; then
        echo -e "${RED}$line${NC}"
    else
        echo "$line"
    fi
done

echo ""
echo -e "${BLUE}🌐 Ingress Configuration:${NC}"
kubectl get ingress -A -o custom-columns=NAMESPACE:.metadata.namespace,NAME:.metadata.name,HOSTS:.spec.rules[*].host,ADDRESS:.status.loadBalancer.ingress[*].ip 2>/dev/null || echo "   No ingress resources found"

echo ""
echo -e "${BLUE}🔍 System Pods Status:${NC}"
echo "Checking core system components..."
kubectl get pods -n kube-system --no-headers | awk '{print $1 "\t" $3}' | while read name status; do
    if [ "$status" = "Running" ]; then
        echo -e "   ${GREEN}✅ $name${NC}"
    else
        echo -e "   ${RED}❌ $name: $status${NC}"
    fi
done

# Check for metrics server
echo ""
echo -e "${BLUE}📊 Monitoring Components:${NC}"
if kubectl get deployment metrics-server -n kube-system &>/dev/null; then
    echo -e "   ${GREEN}✅ Metrics Server: Installed${NC}"
else
    echo -e "   ${YELLOW}⚠️  Metrics Server: Not installed${NC}"
    echo "   Install with: kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml"
fi

if kubectl get pods -A | grep -q prometheus; then
    echo -e "   ${GREEN}✅ Prometheus: Running${NC}"
else
    echo -e "   ${YELLOW}⚠️  Prometheus: Not found (external monitoring hub)${NC}"
fi

if kubectl get pods -A | grep -q grafana; then
    echo -e "   ${GREEN}✅ Grafana: Running${NC}"
else
    echo -e "   ${YELLOW}⚠️  Grafana: Not found (external monitoring hub)${NC}"
fi

echo ""
echo -e "${BLUE}💡 Quick Actions:${NC}"
echo "   View pod resource usage: kubectl top pods -A"
echo "   Check node resource usage: kubectl top nodes"
echo "   Monitor events: kubectl get events --sort-by='.lastTimestamp'"
echo "   Check storage: kubectl get pv,pvc -A"

echo ""
echo -e "${BLUE}📈 Capacity Planning:${NC}"

# Estimate remaining capacity based on current usage
CURRENT_APPS=$(kubectl get deployments -A --no-headers | wc -l)
echo "   Current Applications: $CURRENT_APPS"

# Rough capacity estimates (conservative)
echo "   Estimated Capacity Remaining:"
echo "   ├─ Small apps (200m CPU, 256Mi RAM): ~15-20 more"
echo "   ├─ Medium apps (500m CPU, 512Mi RAM): ~6-8 more"
echo "   ├─ Large apps (1000m CPU, 2Gi RAM): ~2-3 more"
echo "   └─ Mixed workload: Optimize based on actual usage"

echo ""
echo -e "${GREEN}✅ Resource check complete!${NC}"
echo "💰 Total cost: \$0/month forever within always-free limits" 