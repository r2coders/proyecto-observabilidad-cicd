#!/usr/bin/env bash
# Detecta credenciales hardcodeadas en el repositorio (stage 2 del Jenkinsfile)
set -u

PATTERN="(password|secret|token|api_key)[[:space:]]*[:=][[:space:]]*['\"][A-Za-z0-9_-]{12,}['\"]"

if grep -rnIE "$PATTERN" \
    --exclude-dir=.git --exclude-dir=target --exclude-dir=node_modules \
    --exclude="*.enc.env" --exclude="detect-secrets.sh" .; then
  echo "ERROR DE SEGURIDAD: Se detectaron posibles credenciales hardcodeadas."
  exit 1
fi
echo "OK: No se detectaron secretos expuestos en el repositorio."
