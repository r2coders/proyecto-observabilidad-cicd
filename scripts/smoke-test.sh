#!/usr/bin/env bash
set -euo pipefail

BASE_URL="http://localhost:8090"

echo "1. Verificando Balanceador Nginx..."
curl -fsS "${BASE_URL}/nginx-health"

echo "2. Creando 4 ordenes para validar round-robin entre replicas de order-service..."
for i in 1 2 3 4; do
  curl -fsS -X POST "${BASE_URL}/api/orders"     -H "Content-Type: application/json"     -d "{\"customer\":\"Docente_${i}\",\"product\":\"Evaluacion_Final\",\"quantity\":${i},\"price\":150.0}"
  echo ""
done

echo "3. Consultando listado consolidado..."
curl -fsS "${BASE_URL}/api/orders"
echo ""
echo "[OK] Smoke test finalizado correctamente."
