#!/usr/bin/env bash
set -euo pipefail

echo "=========================================================="
echo " DESPLIEGUE ESCALONADO CON CONTROL DE MEMORIA (SERVIDOR 103)"
echo "=========================================================="

./scripts/load-secrets.sh

echo "[1/4] Verificando memoria disponible antes de iniciar..."
free -h

echo "[2/4] Levantando microservicios core + 2 replicas order-service + Nginx LB..."
docker compose -f docker-compose.core.yml up -d

echo "[3/4] Esperando 25s a que Eureka y Config Server esten saludables..."
sleep 25
docker ps --format "table {{.Names}}	{{.Status}}	{{.Ports}}"
free -h

echo "[4/4] Levantando stack de observabilidad (Prometheus, Grafana, OTel, ELK)..."
docker compose -f docker-compose.observability.yml up -d

echo "Despliegue completado. Verifique consumo con: docker stats --no-stream"
