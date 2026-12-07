#!/usr/bin/env bash
set -euo pipefail

echo "=== APLICANDO MEDIDAS BASICAS DE HARDENING EN HOST LINUX ==="
echo "1. Verificando estado de firewall UFW (sin bloquear SSH ni puertos del laboratorio)..."
if command -v ufw >/dev/null 2>&1; then
  sudo ufw allow 22/tcp
  sudo ufw allow 8080/tcp
  sudo ufw allow 8090/tcp
  sudo ufw allow 3000/tcp
  sudo ufw allow 5601/tcp
  sudo ufw allow 9090/tcp
  sudo ufw status || true
fi

echo "1b. Ajustando vm.max_map_count requerido por Elasticsearch..."
sudo sysctl -w vm.max_map_count=262144
grep -q "vm.max_map_count" /etc/sysctl.conf || echo "vm.max_map_count=262144" | sudo tee -a /etc/sysctl.conf >/dev/null

echo "2. Verificando permisos restrictivos en secretos..."
chmod 600 secrets.enc.env scripts/*.sh
chmod +x scripts/*.sh

echo "3. Verificando que contenedores corran con usuario no-root (spring)..."
docker exec order-service-1 id 2>/dev/null || docker ps --filter "name=order-service"
