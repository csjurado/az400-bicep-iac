#!/usr/bin/env bash
# Paso 5 · Reproducibilidad entre entornos: compara los tipos de recurso
# desplegados en dos grupos creados con la MISMA plantilla y distintos
# parámetros. Deben coincidir uno a uno.
# Uso: ./scripts/05-comparar-entornos.sh dev test
set -euo pipefail
ENV_A="${1:-dev}"
ENV_B="${2:-test}"
source "$(dirname "$0")/common.sh" "$ENV_A"
RG_A="${RG_A:-rg-az400-bicep-${ENV_A}}"
RG_B="${RG_B:-rg-az400-bicep-${ENV_B}}"
EVIDENCE_DIR="$REPO_ROOT/docs/evidencias/comparacion"
mkdir -p "$EVIDENCE_DIR"
require_login
start_log "05-comparacion-${ENV_A}-vs-${ENV_B}"
header "COMPARACIÓN DE ENTORNOS: $ENV_A vs $ENV_B"

types() { az resource list -g "$1" --query "[].type" -o tsv | sort; }

log "Recursos en $RG_A"
az resource list -g "$RG_A" --query "sort_by([], &type)[].{Nombre:name, Tipo:type}" -o table
log "Recursos en $RG_B"
az resource list -g "$RG_B" --query "sort_by([], &type)[].{Nombre:name, Tipo:type}" -o table

log "Diferencias de tipos de recurso"
if diff <(types "$RG_A") <(types "$RG_B"); then
  echo "OK: ambos entornos tienen exactamente los mismos tipos y cantidad de recursos."
  echo "RESULTADO: PASS"
else
  echo "RESULTADO: FAIL"
fi
