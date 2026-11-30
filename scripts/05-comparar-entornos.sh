#!/usr/bin/env bash
# Paso 5 · Reproducibilidad entre entornos: compara los recursos de dos
# entornos creados con la MISMA plantilla y distintos parámetros.
# Filtra por la etiqueta environment, así funciona tanto con un único grupo
# asignado por el laboratorio como con un grupo por entorno.
# Uso: ./scripts/05-comparar-entornos.sh dev test
#   Grupos distintos: RG_A=<rg-dev> RG_B=<rg-test> ./scripts/05-comparar-entornos.sh dev test
set -euo pipefail
ENV_A="${1:-dev}"
ENV_B="${2:-test}"
source "$(dirname "$0")/common.sh" "$ENV_A"
RG_A="${RG_A:-$RESOURCE_GROUP}"
if [[ -n "${RG_B:-}" ]]; then :
elif [[ "$RESOURCE_GROUP" == "rg-az400-bicep-${ENV_A}" ]]; then RG_B="rg-az400-bicep-${ENV_B}"
else RG_B="$RESOURCE_GROUP"
fi
EVIDENCE_DIR="$REPO_ROOT/docs/evidencias/comparacion"
mkdir -p "$EVIDENCE_DIR"
require_login
start_log "05-comparacion-${ENV_A}-vs-${ENV_B}"
header "COMPARACIÓN DE ENTORNOS: $ENV_A ($RG_A) vs $ENV_B ($RG_B)"

list() {
  az resource list -g "$1" --tag environment="$2" \
    --query "sort_by([], &type)[].{Nombre:name, Tipo:type}" -o table
}
types() {
  az resource list -g "$1" --tag environment="$2" --query "[].type" -o tsv | sort
}

log "Recursos de $ENV_A"
list "$RG_A" "$ENV_A"
log "Recursos de $ENV_B"
list "$RG_B" "$ENV_B"

A_TYPES="$(types "$RG_A" "$ENV_A")"
B_TYPES="$(types "$RG_B" "$ENV_B")"
[[ -n "$A_TYPES" && -n "$B_TYPES" ]] || { echo "RESULTADO: FAIL (algún entorno no tiene recursos desplegados)"; exit 1; }

log "Diferencias de tipos de recurso"
if diff <(echo "$A_TYPES") <(echo "$B_TYPES"); then
  echo "OK: $(echo "$A_TYPES" | wc -l) recursos en cada entorno, mismos tipos y cantidad."
  echo "RESULTADO: PASS"
else
  echo "RESULTADO: FAIL"
fi
