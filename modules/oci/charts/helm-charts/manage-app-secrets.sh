#!/bin/bash

# Application Secrets Manager for Always-Free Infrastructure
# Usage: ./manage-app-secrets.sh <app-name> <action>

APP_NAME="$1"
ACTION="${2:-create}"

case "$ACTION" in
    "create")
        echo "🔐 Creating secrets for $APP_NAME..."
        
        # Generate cryptographically secure passwords
        ADMIN_PASSWORD=$(openssl rand -base64 32)
        DB_PASSWORD=$(openssl rand -base64 32)
        SECRET_KEY=$(openssl rand -hex 32)
        JWT_SECRET=$(openssl rand -base64 64)
        API_KEY=$(openssl rand -hex 24)
        
        # Generate database-specific passwords
        DB_USERNAME="${APP_NAME}_user"
        
        echo "🔑 Generated secure credentials for $APP_NAME"
        echo "   Admin Password: ${ADMIN_PASSWORD:0:8}..." 
        echo "   Database Password: ${DB_PASSWORD:0:8}..."
        echo "   Database User: $DB_USERNAME"
        
        # Store in Bitwarden with comprehensive secrets
        bw create item '{
          "type": 2,
          "name": "'$APP_NAME' Application Secrets",
          "notes": "Cryptographically secure secrets for '$APP_NAME' application. Generated on $(date). Never share these credentials.",
          "secureNote": {
            "type": 0
          },
          "fields": [
            {"name": "ADMIN_PASSWORD", "value": "'$ADMIN_PASSWORD'", "type": 1},
            {"name": "DATABASE_PASSWORD", "value": "'$DB_PASSWORD'", "type": 1},
            {"name": "DATABASE_USERNAME", "value": "'$DB_USERNAME'", "type": 0},
            {"name": "SECRET_KEY", "value": "'$SECRET_KEY'", "type": 1},
            {"name": "JWT_SECRET", "value": "'$JWT_SECRET'", "type": 1},
            {"name": "API_KEY", "value": "'$API_KEY'", "type": 1},
            {"name": "DOMAIN", "value": "'$APP_NAME'.yourdomain.com", "type": 0},
            {"name": "CREATED_DATE", "value": "$(date -u +%Y-%m-%dT%H:%M:%SZ)", "type": 0}
          ]
        }'
        
        # Create Kubernetes secret with all credentials
        kubectl create namespace apps --dry-run=client -o yaml | kubectl apply -f -
        kubectl create secret generic "$APP_NAME-secrets" \
          --from-literal=admin-password="$ADMIN_PASSWORD" \
          --from-literal=database-password="$DB_PASSWORD" \
          --from-literal=database-username="$DB_USERNAME" \
          --from-literal=secret-key="$SECRET_KEY" \
          --from-literal=jwt-secret="$JWT_SECRET" \
          --from-literal=api-key="$API_KEY" \
          --namespace=apps
          
        # Create database-specific secret for PostgreSQL
        kubectl create secret generic "postgresql-$APP_NAME-secrets" \
          --from-literal=password="$DB_PASSWORD" \
          --from-literal=username="$DB_USERNAME" \
          --namespace=apps \
          --dry-run=client -o yaml | kubectl apply -f -
          
        echo "✅ Secrets created for $APP_NAME"
        echo "🔐 Kubernetes secrets:"
        echo "   • $APP_NAME-secrets (application secrets)"
        echo "   • postgresql-$APP_NAME-secrets (database credentials)"
        echo ""
        echo "📋 Secret keys available:"
        echo "   • admin-password"
        echo "   • database-password / database-username"
        echo "   • secret-key"
        echo "   • jwt-secret"
        echo "   • api-key"
        ;;
        
    "update")
        echo "🔄 Updating secrets for $APP_NAME..."
        
        # Get current secrets from Bitwarden
        ITEM_ID=$(bw list items --search "$APP_NAME Application Secrets" | jq -r '.[0].id')
        
        if [ "$ITEM_ID" = "null" ] || [ -z "$ITEM_ID" ]; then
            echo "❌ No existing secrets found for $APP_NAME"
            echo "Use 'create' action instead"
            exit 1
        fi
        
        # Generate new passwords
        NEW_ADMIN_PASSWORD=$(openssl rand -base64 24)
        NEW_DB_PASSWORD=$(openssl rand -base64 32)
        NEW_SECRET_KEY=$(openssl rand -base64 32)
        
        # Update Bitwarden item
        bw edit item "$ITEM_ID" '{
          "fields": [
            {"name": "ADMIN_PASSWORD", "value": "'$NEW_ADMIN_PASSWORD'", "type": 1},
            {"name": "DATABASE_PASSWORD", "value": "'$NEW_DB_PASSWORD'", "type": 1},
            {"name": "SECRET_KEY", "value": "'$NEW_SECRET_KEY'", "type": 1},
            {"name": "DOMAIN", "value": "'$APP_NAME'.yourdomain.com", "type": 0}
          ]
        }'
        
        # Update Kubernetes secret
        kubectl delete secret "$APP_NAME-secrets" --namespace=apps --ignore-not-found
        kubectl create secret generic "$APP_NAME-secrets" \
          --from-literal=admin-password="$NEW_ADMIN_PASSWORD" \
          --from-literal=database-password="$NEW_DB_PASSWORD" \
          --from-literal=secret-key="$NEW_SECRET_KEY" \
          --namespace=apps
          
        echo "✅ Secrets updated for $APP_NAME"
        ;;
        
    "get")
        echo "🔍 Retrieving secrets for $APP_NAME..."
        
        # Get secrets from Bitwarden
        ITEM_ID=$(bw list items --search "$APP_NAME Application Secrets" | jq -r '.[0].id')
        
        if [ "$ITEM_ID" = "null" ] || [ -z "$ITEM_ID" ]; then
            echo "❌ No secrets found for $APP_NAME"
            exit 1
        fi
        
        bw get item "$ITEM_ID" | jq -r '.fields[] | "\(.name): \(.value)"'
        ;;
        
    "delete")
        echo "🗑️  Deleting secrets for $APP_NAME..."
        kubectl delete secret "$APP_NAME-secrets" --namespace=apps --ignore-not-found
        
        # Find and delete from Bitwarden
        ITEM_ID=$(bw list items --search "$APP_NAME Application Secrets" | jq -r '.[0].id')
        
        if [ "$ITEM_ID" != "null" ] && [ -n "$ITEM_ID" ]; then
            bw delete item "$ITEM_ID"
            echo "✅ Bitwarden item deleted"
        fi
        
        echo "✅ Secrets deleted for $APP_NAME"
        ;;
        
    *)
        echo "Application Secrets Manager"
        echo "Usage: $0 <app-name> [create|update|get|delete]"
        echo ""
        echo "Actions:"
        echo "  create  - Generate new secrets and store in Bitwarden + Kubernetes"
        echo "  update  - Rotate existing secrets with new random values"
        echo "  get     - Retrieve and display current secrets"
        echo "  delete  - Remove secrets from both Bitwarden and Kubernetes"
        echo ""
        echo "Examples:"
        echo "  $0 nextcloud create    # Create secrets for Nextcloud"
        echo "  $0 gitea update        # Rotate Gitea secrets"
        echo "  $0 jellyfin get        # Show Jellyfin secrets"
        echo "  $0 minecraft delete    # Remove Minecraft secrets"
        exit 1
        ;;
esac 