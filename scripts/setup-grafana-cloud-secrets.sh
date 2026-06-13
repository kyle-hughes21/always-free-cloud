#!/usr/bin/env bash
set -e

echo "=== Grafana Cloud Secrets Setup ==="
echo ""
echo "First, sign up at https://grafana.com/auth/sign-up/create-user"
echo "Then get your credentials from: Connections → Hosted Prometheus"
echo ""

# Prompt for Grafana Cloud details
read -p "Grafana Cloud Instance (e.g., yourstack): " GRAFANA_INSTANCE
read -p "Grafana Cloud User ID: " GRAFANA_USER_ID
read -s -p "Grafana Cloud API Key: " GRAFANA_API_KEY
echo ""

# Prometheus remote write
read -p "Prometheus Remote Write URL (e.g., https://prometheus-XXX.grafana.net/api/prom/push): " PROM_URL
read -p "Prometheus Remote Write Username: " PROM_USER
read -s -p "Prometheus Remote Write Password: " PROM_PASS
echo ""

# Loki logs
read -p "Loki URL (e.g., https://logs-XXX.grafana.net/loki/api/v1/push): " LOKI_URL
read -p "Loki Username: " LOKI_USER
read -s -p "Loki Password: " LOKI_PASS
echo ""

# Tempo traces (optional)
read -p "Enable Tempo tracing? (y/n): " ENABLE_TEMPO
if [[ "$ENABLE_TEMPO" == "y" ]]; then
    read -p "Tempo URL (e.g., https://tempo-XXX.grafana.net:443): " TEMPO_URL
    read -p "Tempo Username: " TEMPO_USER
    read -s -p "Tempo Password: " TEMPO_PASS
    echo ""
fi

# Store in Bitwarden
echo "Storing secrets in Bitwarden..."

# Unlock Bitwarden if needed
if ! bw unlock --check 2>/dev/null; then
    echo "❌ Bitwarden is locked. Please unlock it first:"
    echo "  export BW_SESSION=\$(bw unlock --raw)"
    exit 1
fi

# Build JSON for Bitwarden
FIELDS='[
  {"name": "GRAFANA_INSTANCE", "value": "'"$GRAFANA_INSTANCE"'", "type": 0},
  {"name": "GRAFANA_USER_ID", "value": "'"$GRAFANA_USER_ID"'", "type": 0},
  {"name": "GRAFANA_API_KEY", "value": "'"$GRAFANA_API_KEY"'", "type": 1},
  {"name": "PROM_URL", "value": "'"$PROM_URL"'", "type": 0},
  {"name": "PROM_USER", "value": "'"$PROM_USER"'", "type": 0},
  {"name": "PROM_PASS", "value": "'"$PROM_PASS"'", "type": 1},
  {"name": "LOKI_URL", "value": "'"$LOKI_URL"'", "type": 0},
  {"name": "LOKI_USER", "value": "'"$LOKI_USER"'", "type": 0},
  {"name": "LOKI_PASS", "value": "'"$LOKI_PASS"'", "type": 1}'

if [[ "$ENABLE_TEMPO" == "y" ]]; then
    FIELDS="$FIELDS"',
  {"name": "TEMPO_URL", "value": "'"$TEMPO_URL"'", "type": 0},
  {"name": "TEMPO_USER", "value": "'"$TEMPO_USER"'", "type": 0},
  {"name": "TEMPO_PASS", "value": "'"$TEMPO_PASS"'", "type": 1}'
fi

FIELDS="$FIELDS"']'

# Check if item already exists
if bw get item grafana-cloud >/dev/null 2>&1; then
    echo "Updating existing Bitwarden item..."
    ITEM_ID=$(bw get item grafana-cloud | jq -r '.id')
    bw get item grafana-cloud | \
        jq '.fields = '"$FIELDS" | \
        bw encode | \
        bw edit item "$ITEM_ID"
else
    echo "Creating new Bitwarden item..."
    bw get template item | \
        jq '.type = 2 |
            .name = "grafana-cloud" |
            .notes = "Grafana Cloud credentials for monitoring" |
            .fields = '"$FIELDS" | \
        bw encode | \
        bw create item
fi

echo "✅ Secrets stored in Bitwarden under 'grafana-cloud'"
echo ""
echo "Next steps:"
echo "  1. cd modules/oci/k3s/helm-charts"
echo "  2. ./deploy-grafana-agent.sh"
echo "  3. Access dashboards at: https://${GRAFANA_INSTANCE}.grafana.net"
