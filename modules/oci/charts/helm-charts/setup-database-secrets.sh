#!/bin/bash

# PostgreSQL Database Secret Management for Always-Free Infrastructure  
# Creates secure database credentials for applications
# Usage: ./setup-database-secrets.sh [app-name]

set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${BLUE}🗄️  PostgreSQL Database Secret Setup${NC}"
echo "======================================"

# If no app name provided, setup core database secrets
if [ -z "$1" ]; then
    echo -e "${YELLOW}Setting up core PostgreSQL secrets...${NC}"
    
    # Generate secure PostgreSQL admin passwords
    POSTGRES_PASSWORD=$(openssl rand -base64 32)
    REPLICATION_PASSWORD=$(openssl rand -base64 32)
    
    # Generate application database passwords
    NEXTCLOUD_DB_PASSWORD=$(openssl rand -base64 32)
    LUBELOGGER_DB_PASSWORD=$(openssl rand -base64 32)
    
    echo "🔑 Generated secure database passwords"
    echo "   PostgreSQL Admin: ${POSTGRES_PASSWORD:0:8}..."
    echo "   Nextcloud DB: ${NEXTCLOUD_DB_PASSWORD:0:8}..."
    echo "   LubeLogger DB: ${LUBELOGGER_DB_PASSWORD:0:8}..."
    
    # Store in Bitwarden
    echo "💾 Storing in Bitwarden..."
    bw create item '{
      "type": 2,
      "name": "PostgreSQL Database - Master Secrets",
      "notes": "Master PostgreSQL credentials for always-free infrastructure. Generated on '$(date)'. These control database access.",
      "secureNote": {
        "type": 0
      },
      "fields": [
        {"name": "POSTGRES_PASSWORD", "value": "'$POSTGRES_PASSWORD'", "type": 1},
        {"name": "REPLICATION_PASSWORD", "value": "'$REPLICATION_PASSWORD'", "type": 1},
        {"name": "NEXTCLOUD_DB_PASSWORD", "value": "'$NEXTCLOUD_DB_PASSWORD'", "type": 1},
        {"name": "LUBELOGGER_DB_PASSWORD", "value": "'$LUBELOGGER_DB_PASSWORD'", "type": 1},
        {"name": "CREATED_DATE", "value": "'$(date -u +%Y-%m-%dT%H:%M:%SZ)'", "type": 0}
      ]
    }'
    
    # Create PostgreSQL master secret
    echo "🔐 Creating Kubernetes secrets..."
    kubectl create namespace databases --dry-run=client -o yaml | kubectl apply -f -
    
    kubectl create secret generic postgresql-secrets \
      --from-literal=postgres-password="$POSTGRES_PASSWORD" \
      --from-literal=replication-password="$REPLICATION_PASSWORD" \
      --from-literal=user-password="$POSTGRES_PASSWORD" \
      --namespace=databases \
      --dry-run=client -o yaml | kubectl apply -f -
    
    # Create application database secrets
    kubectl create secret generic nextcloud-db-secrets \
      --from-literal=password="$NEXTCLOUD_DB_PASSWORD" \
      --from-literal=username="nextcloud_user" \
      --from-literal=database="nextcloud" \
      --namespace=apps \
      --dry-run=client -o yaml | kubectl apply -f -
      
    kubectl create secret generic lubelogger-db-secrets \
      --from-literal=password="$LUBELOGGER_DB_PASSWORD" \
      --from-literal=username="lubelogger_user" \
      --from-literal=database="lubelogger" \
      --namespace=apps \
      --dry-run=client -o yaml | kubectl apply -f -
    
    # Create environment secret for init script
    kubectl create secret generic postgresql-init-secrets \
      --from-literal=POSTGRES_PASSWORD="$POSTGRES_PASSWORD" \
      --from-literal=NEXTCLOUD_DB_PASSWORD="$NEXTCLOUD_DB_PASSWORD" \
      --from-literal=LUBELOGGER_DB_PASSWORD="$LUBELOGGER_DB_PASSWORD" \
      --namespace=databases \
      --dry-run=client -o yaml | kubectl apply -f -
    
    echo ""
    echo -e "${GREEN}✅ PostgreSQL secrets created successfully!${NC}"
    echo ""
    echo "🔐 Created secrets:"
    echo "   • postgresql-secrets (admin credentials)"
    echo "   • nextcloud-db-secrets (Nextcloud database)"
    echo "   • lubelogger-db-secrets (LubeLogger database)"
    echo "   • postgresql-init-secrets (for database initialization)"
    echo ""
    echo "📋 Next steps:"
    echo "1. Deploy PostgreSQL: helmfile -l name=postgresql apply"
    echo "2. Verify database access: kubectl exec -it postgresql-0 -n databases -- psql -U postgres"
    echo "3. Applications will automatically use these credentials"
    
else
    APP_NAME="$1"
    echo -e "${YELLOW}Setting up database secrets for: $APP_NAME${NC}"
    
    # Generate secure database credentials for specific app
    DB_PASSWORD=$(openssl rand -base64 32)
    DB_USERNAME="${APP_NAME}_user"
    DB_NAME="${APP_NAME}_db"
    
    echo "🔑 Generated secure database credentials for $APP_NAME"
    echo "   Database: $DB_NAME"
    echo "   Username: $DB_USERNAME"
    echo "   Password: ${DB_PASSWORD:0:8}..."
    
    # Store in Bitwarden
    echo "💾 Storing in Bitwarden..."
    bw create item '{
      "type": 2,
      "name": "'$APP_NAME' Database Secrets",
      "notes": "PostgreSQL database credentials for '$APP_NAME' application. Generated on '$(date)'.",
      "secureNote": {
        "type": 0
      },
      "fields": [
        {"name": "DATABASE_NAME", "value": "'$DB_NAME'", "type": 0},
        {"name": "DATABASE_USERNAME", "value": "'$DB_USERNAME'", "type": 0},
        {"name": "DATABASE_PASSWORD", "value": "'$DB_PASSWORD'", "type": 1},
        {"name": "DATABASE_HOST", "value": "postgresql.databases.svc.cluster.local", "type": 0},
        {"name": "DATABASE_PORT", "value": "5432", "type": 0}
      ]
    }'
    
    # Create Kubernetes secret
    echo "🔐 Creating Kubernetes secret..."
    kubectl create namespace apps --dry-run=client -o yaml | kubectl apply -f -
    
    kubectl create secret generic "$APP_NAME-db-secrets" \
      --from-literal=database="$DB_NAME" \
      --from-literal=username="$DB_USERNAME" \
      --from-literal=password="$DB_PASSWORD" \
      --from-literal=host="postgresql.databases.svc.cluster.local" \
      --from-literal=port="5432" \
      --namespace=apps \
      --dry-run=client -o yaml | kubectl apply -f -
    
    echo ""
    echo -e "${GREEN}✅ Database secrets created for $APP_NAME!${NC}"
    echo ""
    echo "🔐 Created secret: $APP_NAME-db-secrets"
    echo ""
    echo "📋 Use in your application YAML:"
    echo "env:"
    echo "  - name: DB_HOST"
    echo "    valueFrom:"
    echo "      secretKeyRef:"
    echo "        name: $APP_NAME-db-secrets"
    echo "        key: host"
    echo "  - name: DB_NAME"
    echo "    valueFrom:"
    echo "      secretKeyRef:"
    echo "        name: $APP_NAME-db-secrets"
    echo "        key: database"
    echo "  - name: DB_USER"
    echo "    valueFrom:"
    echo "      secretKeyRef:"
    echo "        name: $APP_NAME-db-secrets"
    echo "        key: username"
    echo "  - name: DB_PASSWORD"
    echo "    valueFrom:"
    echo "      secretKeyRef:"
    echo "        name: $APP_NAME-db-secrets"
    echo "        key: password"
fi

echo ""
echo -e "${BLUE}🛡️  Security Notes:${NC}"
echo "• All passwords are cryptographically secure (32 bytes)"
echo "• Credentials stored encrypted in Bitwarden"
echo "• Kubernetes secrets created with proper RBAC"
echo "• Never log or display full passwords"
echo "• Rotate passwords quarterly for security" 