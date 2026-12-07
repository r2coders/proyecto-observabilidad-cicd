#!/usr/bin/env bash
set -euo pipefail

echo "[DevSecOps] Desencriptando secretos locales hacia entorno runtime aislado..."
source ./secrets.enc.env

APP_SECRET_TOKEN=$(echo "$APP_SECRET_TOKEN_ENC" | base64 -d)
GRAFANA_ADMIN_PASSWORD=$(echo "$GRAFANA_ADMIN_PASSWORD_ENC" | base64 -d)

cat <<EOF > .secrets.runtime.env
APP_SECRET_TOKEN=${APP_SECRET_TOKEN}
GRAFANA_ADMIN_PASSWORD=${GRAFANA_ADMIN_PASSWORD}
EOF

chmod 600 .secrets.runtime.env
echo "[DevSecOps] Archivo .secrets.runtime.env generado con permisos 600 (ignorado por Git)."
