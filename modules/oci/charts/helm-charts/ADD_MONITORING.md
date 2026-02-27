# Adding Monitoring to Your Applications

Quick guide to enable Grafana Cloud monitoring for your k3s applications.

## For New Deployments

Add these annotations to your pod template:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-app
spec:
  template:
    metadata:
      annotations:
        prometheus.io/scrape: "true"    # Enable metrics scraping
        prometheus.io/port: "8080"      # Port where /metrics is exposed
        prometheus.io/path: "/metrics"  # Optional, defaults to /metrics
    spec:
      containers:
      - name: my-app
        image: my-app:latest
        ports:
        - containerPort: 8080
```

## For Existing Deployments

Patch running deployments:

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

# Code Server
kubectl patch deployment code-server -p '{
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

## Helm Charts

If using Helm charts, add to `values.yaml`:

```yaml
podAnnotations:
  prometheus.io/scrape: "true"
  prometheus.io/port: "8080"
  prometheus.io/path: "/metrics"
```

Or in your chart template (`templates/deployment.yaml`):

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include "app.fullname" . }}
spec:
  template:
    metadata:
      annotations:
        prometheus.io/scrape: "true"
        prometheus.io/port: {{ .Values.service.port | quote }}
        {{- with .Values.podAnnotations }}
        {{- toYaml . | nindent 8 }}
        {{- end }}
```

## Applications with /metrics Endpoint

Many applications expose Prometheus metrics by default:

### Grafana
```bash
kubectl patch deployment grafana -p '{
  "spec": {
    "template": {
      "metadata": {
        "annotations": {
          "prometheus.io/scrape": "true",
          "prometheus.io/port": "3000"
        }
      }
    }
  }
}'
```

### PostgreSQL (with postgres_exporter)
```bash
kubectl patch deployment postgresql-exporter -p '{
  "spec": {
    "template": {
      "metadata": {
        "annotations": {
          "prometheus.io/scrape": "true",
          "prometheus.io/port": "9187"
        }
      }
    }
  }
}'
```

### nginx-ingress
```bash
kubectl patch deployment ingress-nginx-controller -n ingress-nginx -p '{
  "spec": {
    "template": {
      "metadata": {
        "annotations": {
          "prometheus.io/scrape": "true",
          "prometheus.io/port": "10254",
          "prometheus.io/path": "/metrics"
        }
      }
    }
  }
}'
```

## Applications Without /metrics

For apps that don't expose metrics, you can:

### 1. Use exporters

Deploy a sidecar exporter:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-app-with-exporter
spec:
  template:
    metadata:
      annotations:
        prometheus.io/scrape: "true"
        prometheus.io/port: "9102"
    spec:
      containers:
      - name: my-app
        image: my-app:latest
      - name: nginx-exporter
        image: nginx/nginx-prometheus-exporter:latest
        args:
          - -nginx.scrape-uri=http://localhost:8080/stub_status
        ports:
        - containerPort: 9102
```

### 2. Common exporters

- **nginx-prometheus-exporter**: For nginx
- **redis_exporter**: For Redis
- **mysql-exporter**: For MySQL
- **mongodb_exporter**: For MongoDB
- **elasticsearch_exporter**: For Elasticsearch

## Verify Metrics Are Being Collected

### Check if annotations are set
```bash
kubectl get pods -o yaml | grep -A 3 "prometheus.io/scrape"
```

### View Grafana Agent logs
```bash
kubectl logs -n grafana-agent -l app.kubernetes.io/name=grafana-agent | grep -i scrape
```

### Test metrics endpoint
```bash
# Port-forward to the application
kubectl port-forward pod/<POD_NAME> 8080:8080

# Check metrics in another terminal
curl http://localhost:8080/metrics
```

### Check in Grafana Cloud
1. Go to your Grafana Cloud instance
2. Explore → Select "Metrics"
3. Query: `up{job="kubernetes-pods"}`
4. Should see your pods listed

## Common Issues

### Metrics not appearing

**Check pod has metrics endpoint**:
```bash
kubectl exec -it <POD_NAME> -- wget -O- http://localhost:8080/metrics
```

**Verify annotations**:
```bash
kubectl describe pod <POD_NAME> | grep -A 5 Annotations
```

**Check agent can reach pod**:
```bash
kubectl logs -n grafana-agent -l app.kubernetes.io/name=grafana-agent | grep <POD_NAME>
```

### Wrong port

If metrics are on a different port than the main application:

```yaml
annotations:
  prometheus.io/scrape: "true"
  prometheus.io/port: "9102"  # Exporter port, not app port
```

### Custom metrics path

If metrics are not at `/metrics`:

```yaml
annotations:
  prometheus.io/scrape: "true"
  prometheus.io/port: "8080"
  prometheus.io/path: "/actuator/prometheus"  # Spring Boot example
```

## Next Steps

After adding annotations:

1. **Restart pods**: `kubectl rollout restart deployment/<NAME>`
2. **Wait 1-2 minutes** for metrics to appear in Grafana Cloud
3. **Check Grafana Cloud**: Explore → Metrics → Query for your pod
4. **Create dashboards**: Import or create custom dashboards
5. **Set up alerts**: Configure alerts for your application metrics

## Application-Specific Guides

### Spring Boot
```yaml
annotations:
  prometheus.io/scrape: "true"
  prometheus.io/port: "8080"
  prometheus.io/path: "/actuator/prometheus"
```

### Node.js (with prom-client)
```yaml
annotations:
  prometheus.io/scrape: "true"
  prometheus.io/port: "3000"
  prometheus.io/path: "/metrics"
```

### Python (with prometheus-client)
```yaml
annotations:
  prometheus.io/scrape: "true"
  prometheus.io/port: "8000"
  prometheus.io/path: "/metrics"
```

### Go (with promhttp)
```yaml
annotations:
  prometheus.io/scrape: "true"
  prometheus.io/port: "8080"
  prometheus.io/path: "/metrics"
```
