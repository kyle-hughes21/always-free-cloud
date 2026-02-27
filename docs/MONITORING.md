# Monitoring with Grafana Cloud

Professional monitoring for your always-free infrastructure using Grafana Cloud's generous free tier.

## Overview

This guide covers:
- Setting up Grafana Cloud (free tier)
- Deploying Grafana Agent to your k3s cluster
- Adding monitoring to your applications
- Creating dashboards and alerts

## Why Grafana Cloud?

**Free Tier Includes**:
- 10,000 Prometheus metrics series
- 50GB log storage (14-day retention)
- 50GB traces (14-day retention)
- 3 team members
- Public dashboards
- Professional alerting

**Value**: ~$300/month equivalent for $0

**Why Not Self-hosted?**
- Zero maintenance
- Built-in high availability
- Automatic updates
- One-click public dashboards
- Professional support available

## Quick Start

```bash
# 1. Sign up for Grafana Cloud (free)
open https://grafana.com/auth/sign-up/create-user

# 2. Store credentials in Bitwarden
./setup-grafana-cloud-secrets.sh

# 3. Deploy Grafana Agent to k3s
cd modules/oci/k3s/helm-charts
./deploy-grafana-agent.sh

# 4. Access dashboards
open https://yourstack.grafana.net
```

## Detailed Setup

### 1. Create Grafana Cloud Account

1. Go to https://grafana.com/auth/sign-up/create-user
2. Create free account (no credit card required)
3. Choose stack name (e.g., "always-free-cloud")
4. Select free tier

### 2. Get Connection Credentials

**For Prometheus Metrics**:
1. In Grafana Cloud: Home → Connections → Add new connection
2. Select "Hosted Prometheus metrics"
3. Note:
   - URL: `https://prometheus-XXX.grafana.net/api/prom/push`
   - Username: (usually a number)
   - Password: (generate API key)

**For Loki Logs**:
1. Home → Connections → Add new connection
2. Select "Hosted Logs (Loki)"
3. Note:
   - URL: `https://logs-XXX.grafana.net/loki/api/v1/push`
   - Username: (same as Prometheus)
   - Password: (same API key or generate new)

### 3. Store Credentials Securely

Run the interactive setup:

```bash
./setup-grafana-cloud-secrets.sh
```

This stores credentials in Bitwarden for secure access.

### 4. Deploy Grafana Agent

```bash
cd modules/oci/k3s/helm-charts
./deploy-grafana-agent.sh
```

The agent runs as a DaemonSet and automatically:
- Discovers Kubernetes pods with annotations
- Scrapes Prometheus metrics
- Collects logs from all pods
- Sends everything to Grafana Cloud

### 5. Verify Metrics

Go to Grafana Cloud and explore:

```promql
# All Kubernetes pods
up{job="kubernetes-pods"}

# Specific pod metrics
container_cpu_usage_seconds_total

# Application metrics
homeassistant_sensor_state
```

## Adding Monitoring to Applications

### Annotate Your Deployments

For the Grafana Agent to scrape metrics, add annotations:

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

### Quick Patch Existing Apps

```bash
# Homer dashboard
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

# Generic template
kubectl patch deployment <APP_NAME> -p '{
  "spec": {
    "template": {
      "metadata": {
        "annotations": {
          "prometheus.io/scrape": "true",
          "prometheus.io/port": "<PORT>"
        }
      }
    }
  }
}'
```

### Using Helm Charts

Add to your Helm values:

```yaml
podAnnotations:
  prometheus.io/scrape: "true"
  prometheus.io/port: "8080"
  prometheus.io/path: "/metrics"
```

### Applications with Built-in Metrics

Many applications expose Prometheus metrics by default:

- **Grafana**: Port 3000
- **Prometheus**: Port 9090
- **PostgreSQL** (with exporter): Port 9187
- **nginx-ingress**: Port 10254
- **Node.js** (with prom-client): Custom port
- **Spring Boot**: Port 8080, path `/actuator/prometheus`

## Pre-built Dashboards

### Import Community Dashboards

1. Go to Dashboards → New → Import
2. Popular dashboard IDs:
   - **15661** - Kubernetes cluster monitoring
   - **15760** - Kubernetes pod monitoring
   - **13639** - Kubernetes logs
   - **1860** - Node exporter full
   - **7362** - PostgreSQL database

### Create Custom Dashboards

Example queries:

**Pod CPU Usage**:
```promql
sum(rate(container_cpu_usage_seconds_total{namespace="default"}[5m])) by (pod)
```

**Pod Memory Usage**:
```promql
sum(container_memory_working_set_bytes{namespace="default"}) by (pod) / 1024 / 1024
```

**Application Request Rate**:
```promql
rate(http_requests_total[5m])
```

**Pod Restarts**:
```promql
kube_pod_container_status_restarts_total
```

## Alerting

### Create Alert Rules

1. Go to Alerting → Alert rules → New alert rule

**Example: High CPU Alert**:
```promql
sum(rate(container_cpu_usage_seconds_total{namespace="default"}[5m])) by (pod) > 0.8
```

**Example: Pod Down**:
```promql
up{job="kubernetes-pods"} == 0
```

**Example: High Memory**:
```promql
sum(container_memory_working_set_bytes) by (pod) 
/ sum(container_spec_memory_limit_bytes) by (pod) > 0.9
```

### Configure Notifications

1. Alerting → Contact points → New contact point
2. Choose notification channel:
   - **Email**: Built-in
   - **Slack**: Webhook URL
   - **Discord**: Webhook URL
   - **PagerDuty**: Integration key
   - **Telegram**: Bot token

3. Create notification policy to route alerts

## Public Dashboards

Share dashboards as status pages:

1. Open dashboard
2. Share icon → Public dashboard
3. Enable public access
4. Copy public URL
5. Embed in Homer or your website

Example: Create a public status page showing service health.

## Cost Management

### Free Tier Limits

- 10,000 active metric series
- 50GB log ingestion/month
- 14-day retention
- 3 users

### Stay Within Free Tier

**Reduce cardinality**:
```yaml
# In grafana-agent-values.yaml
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
  }
}
```

**Monitor usage**:
1. Go to Administration → Usage stats
2. View current vs limits
3. Set alerts before hitting limits

## Troubleshooting

### No Metrics Appearing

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
kubectl exec -n grafana-agent -it <pod-name> -- sh
curl -u "$PROM_USER:$PROM_PASS" "$PROM_URL"
```

### No Logs Appearing

**Check pod has logs**:
```bash
kubectl logs <pod-name>
```

**Verify Loki URL**:
```bash
kubectl get secret grafana-cloud-credentials -n grafana-agent \
  -o jsonpath='{.data.loki-url}' | base64 -d
```

### High Cardinality Warning

If you hit the 10k series limit:

1. Identify high-cardinality metrics in Grafana Cloud
2. Add label drop rules
3. Aggregate metrics before sending
4. Disable unused metrics

## Legacy: Self-hosted GCP Monitoring

Previous versions of this project used self-hosted Grafana on GCP's free tier. This approach:

- ❌ Required manual setup (4-6 hours)
- ❌ Needed weekly maintenance
- ❌ Limited by VM resources
- ❌ Required manual backups
- ❌ Complex high availability setup

Grafana Cloud is now the recommended approach:

- ✅ 30-minute setup
- ✅ Zero maintenance
- ✅ Professional features
- ✅ Built-in HA and backups
- ✅ Still $0/month

If you need the old GCP approach for some reason, it's documented in `terragrunt/gcp/README.md`.

## Next Steps

1. **Import dashboards**: Start with dashboard ID 15661
2. **Set up alerts**: Configure notifications for critical issues
3. **Create custom dashboards**: Build dashboards for your apps
4. **Enable SLO tracking**: Set service level objectives
5. **Share public dashboards**: Create status pages

## Resources

- [Grafana Cloud Free Tier](https://grafana.com/pricing/)
- [Grafana Agent Docs](https://grafana.com/docs/agent/latest/)
- [Kubernetes Monitoring](https://grafana.com/docs/grafana-cloud/kubernetes-monitoring/)
- [PromQL Guide](https://prometheus.io/docs/prometheus/latest/querying/basics/)
- [Dashboard Gallery](https://grafana.com/grafana/dashboards/)
