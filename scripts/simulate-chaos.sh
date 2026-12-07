#!/usr/bin/env bash
set -euo pipefail

BASE_URL="http://localhost:8090"

echo "=== PRUEBA DE OPERACIONES EN PRODUCCION Y CAOS LOCAL ==="
echo "[1] Provocando error HTTP 500 controlado (genera log ERROR en ELK y alerta en Prometheus)..."
curl -s "${BASE_URL}/api/orders/simulate-error" || true
echo ""

echo "[2] Provocando latencia de 2000ms..."
curl -s "${BASE_URL}/api/orders/simulate-latency?ms=2000"
echo ""

echo "[3] Provocando caida (crash) de una replica de order-service..."
curl -s -X POST "${BASE_URL}/api/orders/simulate-crash" || true
echo ""

echo "Esperando 12 segundos para observar auto-recuperacion de Docker (restart: unless-stopped)..."
sleep 12
docker ps --filter "name=order-service" --format "table {{.Names}}	{{.Status}}"
