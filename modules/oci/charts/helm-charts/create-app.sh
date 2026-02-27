#!/bin/bash

# Semi-Automated Application Creator for Always-Free Infrastructure
# Usage: ./create-app.sh <app-name> <image> <port> [domain]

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

echo "🚀 Creating application: $APP_NAME"
echo "   Image: $APP_IMAGE"
echo "   Port: $APP_PORT"  
echo "   Domain: $APP_DOMAIN"

# Create directory structure
mkdir -p "$APP_NAME"/{templates,values}

# Generate Chart.yaml
cat > "$APP_NAME/Chart.yaml" << EOL
apiVersion: v2
name: $APP_NAME
description: $APP_NAME application for always-free infrastructure
type: application
version: 0.1.0
appVersion: "latest"

dependencies:
  - name: hull
    version: "1.31.0"
    repository: "https://vidispine.github.io/hull"

keywords:
  - $APP_NAME
  - self-hosted
  - always-free

maintainers:
  - name: Always-Free Infrastructure
    email: admin@yourdomain.com
EOL

# Generate values.yaml with HULL framework
cat > "$APP_NAME/values.yaml" << EOL
# $APP_NAME Helm Chart using HULL framework

hull:
  config:
    general:
      data:
        installation:
          config:
            general:
              namespace: apps

  objects:
    deployment:
      $APP_NAME:
        enabled: true
        replicas: 1
        pod:
          containers:
            $APP_NAME:
              image:
                repository: "${APP_IMAGE%:*}"
                tag: "${APP_IMAGE#*:}"
              ports:
                http:
                  containerPort: $APP_PORT
                  protocol: TCP
              env:
                - name: TZ
                  value: "UTC"
                # SECURE: Add application-specific secrets here
                # Example secrets - customize based on your application needs
                - name: ADMIN_PASSWORD
                  valueFrom:
                    secretKeyRef:
                      name: $APP_NAME-secrets
                      key: admin-password
                # Uncomment and customize based on your application:
                # - name: DATABASE_PASSWORD
                #   valueFrom:
                #     secretKeyRef:
                #       name: $APP_NAME-secrets
                #       key: database-password
                # - name: SECRET_KEY
                #   valueFrom:
                #     secretKeyRef:
                #       name: $APP_NAME-secrets
                #       key: secret-key
                # - name: API_KEY
                #   valueFrom:
                #     secretKeyRef:
                #       name: $APP_NAME-secrets
                #       key: api-key
              livenessProbe:
                httpGet:
                  path: /
                  port: http
                initialDelaySeconds: 60
                periodSeconds: 30
                timeoutSeconds: 10
                failureThreshold: 3
              readinessProbe:
                httpGet:
                  path: /
                  port: http
                initialDelaySeconds: 30
                periodSeconds: 15
                timeoutSeconds: 5
                failureThreshold: 3
              resources:
                limits:
                  cpu: 500m
                  memory: 512Mi
                requests:
                  cpu: 200m
                  memory: 256Mi
              volumeMounts:
                data:
                  mountPath: /data
          volumes:
            data:
              persistentVolumeClaim:
                claimName: $APP_NAME-data
        
    service:
      $APP_NAME:
        enabled: true
        type: ClusterIP
        ports:
          http:
            port: $APP_PORT
            targetPort: http
            protocol: TCP

    persistentvolumeclaim:
      $APP_NAME-data:
        enabled: true
        spec:
          accessModes:
            - ReadWriteOnce
          resources:
            requests:
              storage: 10Gi
          storageClassName: oci-bv

    ingress:
      $APP_NAME:
        enabled: true
        annotations:
          kubernetes.io/ingress.class: nginx
          nginx.ingress.kubernetes.io/ssl-redirect: "false"
          nginx.ingress.kubernetes.io/force-ssl-redirect: "false"
        hosts:
          - host: $APP_DOMAIN
            paths:
              - path: /
                pathType: Prefix
                backend:
                  service:
                    name: $APP_NAME
                    port:
                      name: http

# Application configuration
$APP_NAME:
  domain: "$APP_DOMAIN"
  port: $APP_PORT
  
  # Resource limits (always-free optimized)
  resources:
    limits:
      cpu: 500m
      memory: 512Mi
    requests:
      cpu: 200m
      memory: 256Mi
      
  # Storage configuration
  storage:
    data: 10Gi
    storageClass: oci-bv
EOL

# Generate README.md
cat > "$APP_NAME/README.md" << EOL
# $APP_NAME Helm Chart

$APP_NAME application deployed on always-free Oracle Cloud infrastructure.

## Features

- **Image**: $APP_IMAGE
- **Domain**: $APP_DOMAIN
- **Port**: $APP_PORT
- **Storage**: 10Gi persistent storage
- **Security**: Cloudflare tunnel with zero public IP exposure

## Deployment

\`\`\`bash
# Deploy the application
helmfile -l name=$APP_NAME apply

# Check status
kubectl get pods -l app.kubernetes.io/name=$APP_NAME

# Access logs
kubectl logs -l app.kubernetes.io/name=$APP_NAME -f
\`\`\`

## Access

- **Professional URL**: https://$APP_DOMAIN
- **Tailscale**: https://oracle-k3s-control-plane.your-tailnet.ts.net (add to /etc/hosts)
- **VPN**: Direct access via home network tunnel

## Configuration

Edit \`values.yaml\` to customize:
- Resource limits
- Storage size
- Environment variables
- Ingress settings

## Monitoring

Application metrics available in Grafana at:
https://grafana.yourdomain.com

## Troubleshooting

\`\`\`bash
# Check pod status
kubectl describe pod -l app.kubernetes.io/name=$APP_NAME

# View events
kubectl get events --sort-by=.lastTimestamp

# Test connectivity
kubectl port-forward svc/$APP_NAME $APP_PORT:$APP_PORT
\`\`\`
EOL

# Add to helmfile
echo ""
echo "🔧 Adding to helmfile.yaml..."
cat << EOL >> helmfile.yaml

  - name: $APP_NAME
    namespace: apps
    createNamespace: true
    chart: ./charts/$APP_NAME
    values:
      - values/apps/$APP_NAME.yaml
    needs:
      - ingress-nginx/ingress-nginx
    priority: -10
EOL

# Create values file
mkdir -p values/apps
cat > "values/apps/$APP_NAME.yaml" << EOL
# $APP_NAME configuration for your domain

hull:
  objects:
    ingress:
      $APP_NAME:
        hosts:
          - host: $APP_DOMAIN
            paths:
              - path: /
                pathType: Prefix

$APP_NAME:
  domain: "$APP_DOMAIN"
EOL

echo ""
echo "✅ Application $APP_NAME created successfully!"
echo ""
echo "Next steps:"
echo "1. Review and customize: $APP_NAME/values.yaml"
echo "2. Deploy: helmfile -l name=$APP_NAME apply"
echo "3. Add to tunnel: Edit cloudflared config for $APP_DOMAIN"
echo "4. Test access: https://$APP_DOMAIN"
echo ""
echo "📊 Resource allocation:"
echo "   CPU: 200m-500m (leaves you $(echo "4000 - 500" | bc)m+ available)"
echo "   Memory: 256-512Mi (leaves you plenty of 24GB available)"
echo "   Storage: 10Gi (leaves you $(echo "200 - 10" | bc)Gi+ available)" 