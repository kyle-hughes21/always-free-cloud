# LubeLogger Helm Chart

LubeLogger is a web-based vehicle service records and maintenance tracker built on .NET. This Helm chart deploys LubeLogger on your always-free Oracle Cloud k3s cluster using the HULL framework.

## Features

- **Vehicle Management**: Track multiple vehicles and their maintenance records
- **Service Records**: Log oil changes, repairs, inspections, and more
- **File Attachments**: Store receipts, photos, and documents
- **Maintenance Reminders**: Get notified when services are due
- **User Authentication**: Secure access to your maintenance data
- **PostgreSQL Integration**: Persistent data storage

## Prerequisites

- Kubernetes cluster (Oracle Cloud k3s)
- Helm 3.x
- PostgreSQL database (deployed separately)
- Ingress controller (Traefik)
- cert-manager (for TLS certificates)

## Installation

1. **Deploy PostgreSQL first** (see postgresql chart in this directory)

2. **Create secrets** using your secret management tool:
   ```bash
   # Generate secure secrets
   JWT_SECRET=$(openssl rand -base64 32)
   HASH_SALT=$(openssl rand -base64 32)
   POSTGRES_PASSWORD="your-secure-postgres-password"
   
   # Create Kubernetes secret
   kubectl create secret generic lubelogger-secrets \
     --from-literal=postgres-connection="Server=postgresql.default.svc.cluster.local;Database=lubelogger;User Id=lubelogger;Password=${POSTGRES_PASSWORD};" \
     --from-literal=jwt-secret="${JWT_SECRET}" \
     --from-literal=hash-salt="${HASH_SALT}"
   ```

3. **Update values.yaml** with your domain:
   ```yaml
   hull:
     objects:
       ingress:
         lubelogger:
           hosts:
             - host: lubelogger.your-domain.com
   ```

4. **Install the chart**:
   ```bash
   helm dependency update
   helm install lubelogger . -n lubelogger --create-namespace
   ```

## Configuration

### Security Settings

- **Authentication**: Enabled by default for security
- **Registration**: Disabled by default - create users manually
- **File Uploads**: Limited to safe file types and 10MB max size

### Storage

The chart creates three persistent volumes:
- **Config** (1Gi): Application configuration
- **Data** (5Gi): Database and application data
- **Uploads** (10Gi): User-uploaded files (receipts, photos)

All volumes use Oracle Cloud's block storage (`oci-bv` storage class).

### Resource Limits

Configured for always-free Oracle Cloud constraints:
- **CPU**: 100m request, 500m limit
- **Memory**: 128Mi request, 512Mi limit

### Database Connection

LubeLogger requires a PostgreSQL database. The connection string should be provided via the `lubelogger-secrets` secret:

```
Server=postgresql.default.svc.cluster.local;Database=lubelogger;User Id=lubelogger;Password=YOUR_PASSWORD;
```

## Access

Once deployed, access LubeLogger at: `https://lubelogger.your-domain.com`

### Default Setup

1. **Create first user**: Access the admin interface to create your account
2. **Add vehicles**: Start by adding your vehicles to the system
3. **Import data**: Use CSV import if migrating from other tools
4. **Set reminders**: Configure maintenance intervals

## Integration with Always-Free Infrastructure

This chart is optimized for the always-free Oracle Cloud setup:

- **Storage**: Uses Oracle block volumes (200GB total available)
- **Resources**: Fits within ARM instance memory limits
- **Networking**: Integrates with Traefik ingress
- **Monitoring**: Exports metrics for Grafana (on GCP instance)

## Monitoring

LubeLogger metrics are available for Prometheus scraping:
- Application health endpoints
- Custom maintenance metrics
- File upload statistics

## Backup

Important data to backup:
- PostgreSQL database
- `/app/data` volume (application data)
- `/app/wwwroot/uploads` volume (user files)

Use Oracle Cloud's block volume snapshots for automated backups.

## Troubleshooting

### Common Issues

1. **Pod not starting**: Check secret configuration
2. **Database connection**: Verify PostgreSQL is running and accessible
3. **File uploads failing**: Check volume mounts and permissions
4. **Ingress not working**: Verify DNS and cert-manager configuration

### Logs

```bash
kubectl logs -n lubelogger -l app.kubernetes.io/name=lubelogger
```

### Resource Usage

Monitor resource usage to stay within always-free limits:
```bash
kubectl top pods -n lubelogger
```

## Contributing

This chart uses the HULL framework for better maintainability. To modify:

1. Update `values.yaml` for configuration changes
2. Use HULL transformations for complex logic
3. Test in a development cluster first

## License

This chart is part of the Always-Free Infrastructure project and is provided under the MIT license.
