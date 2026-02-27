# Grafana Cloud Integration Guide

Replace self-hosted monitoring with Grafana Cloud's generous free tier for professional observability.

## Why Grafana Cloud?

**Free Tier Includes**:
- 10,000 series for Prometheus metrics
- 50GB logs with 14-day retention  
- 50GB traces with 14-day retention
- 10,000 frontend errors
- 3 active team members
- Public dashboards & alerting

**Value**: ~$300/month equivalent for $0

## Architecture

```
┌─────────────────────────────────────────┐
│  Oracle Cloud k3s Cluster               │
│                                          │
│  ┌────────────────────────────────┐    │
│  │ Grafana Agent (DaemonSet)      │    │
│  │ - Scrapes Prometheus metrics   │────┼──┐
│  │ - Collects logs from pods      │    │  │
│  │ - Traces from applications     │    │  │
│  └────────────────────────────────┘    │  │
│                                          │  │
│  ┌────────────────────────────────┐    │  │
│  │ Your Applications              │    │  │
│  │ - Homer, Code Server, etc      │────┼──┤
│  │ - Expose /metrics endpoint     │    │  │
│  └────────────────────────────────┘    │  │
└─────────────────────────────────────────┘  │
                                              │
                 TLS/HTTPS over Internet      │
                                              │
┌─────────────────────────────────────────┐  │
│  Grafana Cloud (Free Tier)              │◄─┘
│                                          │
│  - Prometheus (10k series)               │
│  - Loki (50GB logs, 14d retention)       │
│  - Tempo (50GB traces, 14d retention)    │
│  - Unified dashboards & alerts           │
│  - Public sharing                        │
└─────────────────────────────────────────┘
        │
        ▼
   Access at:
   https://yourstack.grafana.net
```

## Quick Setup

```bash
# 1. Sign up for Grafana Cloud
open https://grafana.com/auth/sign-up/create-user

# 2. Get your credentials from Grafana Cloud
# Go to: Home → Connections → Add new connection → Hosted Prometheus metrics
# Copy the URL, username, and password for Prometheus
# Repeat for Loki logs

# 3. Store secrets in Bitwarden
./setup-grafana-cloud-secrets.sh

# 4. Deploy Grafana Agent to k3s
cd modules/oci/k3s/helm-charts
./deploy-grafana-agent.sh

# 5. Access your dashboards
# https://yourstack.grafana.net
```

## Detailed Setup Steps

### 1. Sign Up for Grafana Cloud

1. Go to https://grafana.com/auth/sign-up/create-user
2. Create a free account
3. Choose a stack name (e.g., "always-free-cloud")
4. Select the free tier

### 2. Get Connection Details

**For Prometheus Metrics**:
1. In Grafana Cloud, go to: Home → Connections
2. Click "Add new connection"
3. Select "Hosted Prometheus metrics"
4. Copy the following:
   - Remote write URL (e.g., `https://prometheus-XXX.grafana.net/api/prom/push`)
   - Username (usually a number like `123456`)
   - Password/API key

**For Loki Logs**:
1. Go to: Home → Connections
2. Click "Add new connection"  
3. Select "Hosted Logs (Loki)"
4. Copy the following:
   - Loki URL (e.g., `https://logs-XXX.grafana.net/loki/api/v1/push`)
   - Username (usually same as Prometheus)
   - Password/API key

### 3. Store Secrets

Run the setup script:
```bash
./setup-grafana-cloud-secrets.sh
```

This will prompt you for your Grafana Cloud credentials and store them securely in Bitwarden.

### 4. Deploy Grafana Agent

```bash
cd modules/oci/k3s/helm-charts
./deploy-grafana-agent.sh
```

This deploys the Grafana Agent as a DaemonSet that will:
- Scrape metrics from pods with annotations
- Collect logs from all pods
- Send everything to Grafana Cloud

### 5. Annotate Your Applications

For the agent to scrape metrics from your apps, add these annotations:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-app
spec:
  template:
    metadata:
      annotations:
        prometheus.io/scrape: "true"
        prometheus.io/port: "8080"
        prometheus.io/path: "/metrics"  # optional, defaults to /metrics
```

Or patch existing deployments:
```bash
kubectl patch deployment homer -p '{
  "spec": {
    "template": {
      "metadata": {
        "annotations": {
          "prometheus.io/scrape": "true",
          "prometheus.io/port": "8080"
        }
      }
    }
  }
}'
```

## Pre-built Dashboards

Grafana Cloud includes many pre-built dashboards. Import these popular ones:

1. Go to Dashboards → New → Import
2. Enter dashboard ID:
   - **15661** - Kubernetes cluster monitoring
   - **15760** - Kubernetes pod monitoring  
   - **13639** - Kubernetes application logs
   - **1860** - Node exporter full
   - **7362** - PostgreSQL database
   - **3662** - Prometheus 2.0 stats

## Alerting

### Create Alert Rules

1. Go to Alerting → Alert rules → New alert rule
2. Example: High CPU alert

```yaml
# Query
sum(rate(container_cpu_usage_seconds_total{namespace!=""}[5m])) by (pod, namespace) > 0.8

# Evaluate every: 1m
# For: 5m

# Labels
severity: warning

# Annotations  
summary: "High CPU on {{ $labels.namespace }}/{{ $labels.pod }}"
description: "CPU usage is {{ $value | humanizePercentage }}"
```

### Configure Notifications

1. Go to Alerting → Contact points
2. Add notification channel:
   - **Email**: Use your email
   - **Slack**: Add webhook URL
   - **Discord**: Add webhook URL
   - **PagerDuty**: Add integration key

3. Create notification policy to route alerts

## Public Dashboards

Share your dashboards publicly (great for status pages):

1. Open any dashboard
2. Click Share icon → Public dashboard
3. Enable public access
4. Copy the public URL
5. Optionally embed in your website

Example: Create a status page showing your services' health

## Useful Queries

### Prometheus Queries

**Pod CPU usage**:
```promql
sum(rate(container_cpu_usage_seconds_total{namespace="default"}[5m])) by (pod)
```

**Pod memory usage**:
```promql
sum(container_memory_working_set_bytes{namespace="default"}) by (pod) / 1024 / 1024
```

**Pod restart count**:
```promql
kube_pod_container_status_restarts_total
```

**HTTP request rate**:
```promql
rate(http_requests_total[5m])
```

### Loki (Log) Queries

**All logs from a pod**:
```logql
{namespace="default", pod="homer-xxx"}
```

**Error logs**:
```logql
{namespace="default"} |= "error" or "ERROR"
```

**JSON log parsing**:
```logql
{namespace="default"} | json | level="error"
```

## Cost Management

### Free Tier Limits
- 10,000 active Prometheus series
- 50GB log ingestion per month
- 14-day retention
- 3 active users

### Monitor Your Usage
1. Go to Administration → Usage stats
2. View current usage vs limits
3. Set up alerts before hitting limits

### Stay Within Free Tier

**Reduce metric cardinality**:
```yaml
# In grafana-agent-values.yaml, add relabeling
rule {
  action = "labeldrop"
  regex  = "instance|container_id|pod_ip"
}
```

**Sample high-volume logs**:
```yaml
# Only send 10% of debug logs
discovery.relabel "sample_logs" {
  rule {
    source_labels = ["level"]
    regex         = "debug"
    action        = "keep"
    modulus       = 10
    target_label  = "__tmp_hash"
    replacement   = "0"
  }
}
```

**Shorter retention for some data**:
- Use Grafana's data retention policies
- Archive less important metrics/logs

## Troubleshooting

### No Data Appearing

**Check agent is running**:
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
# Get a shell in the agent pod
kubectl exec -n grafana-agent -it <pod-name> -- sh

# Test Prometheus endpoint
curl -u "$PROMETHEUS_USER:$PROMETHEUS_PASS" "$PROMETHEUS_URL"

# Test Loki endpoint  
curl -u "$LOKI_USER:$LOKI_PASS" "$LOKI_URL"
```

### High Cardinality Warning

If you hit the 10k series limit:

1. Identify high-cardinality metrics in Grafana Cloud
2. Add label drop rules to reduce cardinality
3. Aggregate metrics before sending
4. Disable metrics you don't need

### Logs Not Showing

**Check pod annotations**:
```bash
kubectl get pods -o yaml | grep -A 5 annotations
```

**Verify log volume**:
```bash
kubectl logs <pod-name> | wc -l
```

**Check agent log collection**:
```bash
kubectl logs -n grafana-agent <pod> | grep loki
```

## Comparison: Self-hosted vs Grafana Cloud

| Feature | Self-hosted GCP | Grafana Cloud |
|---------|----------------|---------------|
| Setup time | 4-6 hours | 30 minutes |
| Maintenance | Weekly | Zero |
| Updates | Manual | Automatic |
| High availability | DIY | Built-in |
| Backup | Manual | Automatic |
| Alerting | Configure | Pre-configured |
| Public dashboards | Complex | One-click |
| Team access | 1 user | 3 users |
| Storage | VM limited | 50GB logs + 10k series |
| Cost | $0 | $0 |
| Scalability | Limited | Unlimited (paid) |

## Migration from Self-hosted

If you have existing Grafana:

1. **Export dashboards**:
   - In self-hosted Grafana: Dashboard → Share → Export → Save
   - In Grafana Cloud: Dashboards → Import → Upload JSON

2. **Recreate alerts**:
   - Export alert rules from self-hosted
   - Manually recreate in Grafana Cloud (formats may differ)

3. **Deploy agent**:
   ```bash
   ./deploy-grafana-agent.sh
   ```

4. **Verify data flow**:
   - Check metrics appearing in Grafana Cloud
   - Verify logs are coming through
   - Test alerts are firing

5. **Decommission old setup**:
   - Once verified, remove GCP monitoring VM
   - Update documentation

## Next Steps

1. **Explore dashboards**: Check out the pre-built Kubernetes dashboards
2. **Set up alerts**: Configure notifications for critical issues
3. **Create custom dashboards**: Build dashboards specific to your apps
4. **Enable SLO tracking**: Set service level objectives
5. **Public status page**: Share a dashboard as your status page

## Resources

- [Grafana Cloud Free Tier](https://grafana.com/pricing/)
- [Grafana Agent Docs](https://grafana.com/docs/agent/latest/)
- [Kubernetes Monitoring](https://grafana.com/docs/grafana-cloud/kubernetes-monitoring/)
- [PromQL Basics](https://prometheus.io/docs/prometheus/latest/querying/basics/)
- [LogQL Guide](https://grafana.com/docs/loki/latest/logql/)
- [Dashboard Gallery](https://grafana.com/grafana/dashboards/)
