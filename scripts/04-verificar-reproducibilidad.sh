#!/usr/bin/env bash
# Paso 4 · Verificación de reproducibilidad / idempotencia.
#  a) what-if sobre la infraestructura ya desplegada: lo esperado es que todo
#     sea NoChange (la plantilla describe exactamente el estado actual).
#  b) con --redesplegar: vuelve a desplegar y compara el inventario de recursos
#     antes y después (no deben aparecer duplicados ni desaparecer recursos).
# Uso: ./scripts/04-verificar-reproducibilidad.sh [dev|test] [--redesplegar]
source "$(dirname "$0")/common.sh" "${1:-}"
REDEPLOY=false
[[ "${2:-}" == "--redesplegar" ]] && REDEPLOY=true

require_login
require_password
start_log "04-reproducibilidad"
header "VERIFICACIÓN DE REPRODUCIBILIDAD"

[[ "$(az group exists --name "$RESOURCE_GROUP")" == "true" ]] \
  || { echo "ERROR: '$RESOURCE_GROUP' no existe; despliega primero con 03-desplegar.sh"; exit 1; }

inventory() {
  az resource list -g "$RESOURCE_GROUP" --tag environment="$ENVIRONMENT" \
    --query "[].id" -o tsv | tr '[:upper:]' '[:lower:]' | sort
}

log "a) What-if contra el estado actual"
JSON_FILE="$EVIDENCE_DIR/04-what-if-post-${TS}.json"
az deployment group what-if -g "$RESOURCE_GROUP" --parameters "$PARAMS_FILE" \
  --no-pretty-print > "$JSON_FILE"

jq -r '.changes | group_by(.changeType) | .[] | "\(.[0].changeType): \(length)"' "$JSON_FILE"

PENDING=$(jq '[.changes[] | select(.changeType != "NoChange" and .changeType != "Ignore")] | length' "$JSON_FILE")
if [[ "$PENDING" -eq 0 ]]; then
  echo "OK: 0 cambios pendientes. El estado real coincide con el código."
  WHATIF_RESULT="PASS"
else
  echo "ATENCIÓN: $PENDING recurso(s) con diferencias:"
  jq -r '.changes[] | select(.changeType != "NoChange" and .changeType != "Ignore")
         | "   [\(.changeType)] \(.resourceId | split("/") | .[-1])  props: \([.delta[]?.path] | join(", "))"' "$JSON_FILE"
  echo "   (Algunas propiedades calculadas por Azure pueden aparecer como 'ruido' de what-if."
  echo "    Revisa si son cambios reales o propiedades de solo lectura.)"
  WHATIF_RESULT="REVISAR"
fi

INVENTORY_RESULT="NO EJECUTADO"
if $REDEPLOY; then
  log "b) Redespliegue idempotente"
  BEFORE="$(inventory)"
  az deployment group create -g "$RESOURCE_GROUP" -n "az400-${ENVIRONMENT}-redeploy-${TS}" \
    --parameters "$PARAMS_FILE" -o none
  AFTER="$(inventory)"
  echo "Recursos antes: $(echo "$BEFORE" | wc -l) · después: $(echo "$AFTER" | wc -l)"
  if diff <(echo "$BEFORE") <(echo "$AFTER"); then
    echo "OK: el inventario es idéntico tras redesplegar."
    INVENTORY_RESULT="PASS"
  else
    INVENTORY_RESULT="FAIL"
  fi
fi

log "RESUMEN"
printf '%-34s %s\n' "What-if sin cambios pendientes:" "$WHATIF_RESULT"
printf '%-34s %s\n' "Inventario idéntico al redesplegar:" "$INVENTORY_RESULT"
