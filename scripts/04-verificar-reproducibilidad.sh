#!/usr/bin/env bash
# Paso 4 · Verificación de reproducibilidad / idempotencia.
#  a) what-if sobre la infraestructura ya desplegada: lista las diferencias
#     entre el código y el estado real.
#  b) con --redesplegar: vuelve a desplegar la MISMA plantilla y comprueba que
#     - el inventario de recursos es idéntico (sin duplicados ni pérdidas), y
#     - las diferencias del what-if persisten tras aplicar el código. Una
#       diferencia real desaparece al redesplegar; si persiste, es "ruido" de
#       what-if (propiedades que Azure calcula o completa por su cuenta).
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

# Recursos del entorno (filtrados por la etiqueta environment).
inventory() {
  az resource list -g "$RESOURCE_GROUP" \
    --query "[?tags.environment=='${ENVIRONMENT}'].id" -o tsv | tr '[:upper:]' '[:lower:]' | sort
}

# Ejecuta what-if y devuelve "recurso|propiedad" por cada diferencia pendiente.
whatif_diffs() {
  local out="$1"
  az deployment group what-if -g "$RESOURCE_GROUP" --parameters "$PARAMS_FILE" \
    --no-pretty-print > "$out"
  jq -r '.changes[] | select(.changeType != "NoChange" and .changeType != "Ignore")
         | (.resourceId | split("/") | .[-1]) as $r
         | if (.delta | length) > 0 then (.delta[] | "\($r)|\(.path)") else "\($r)|\(.changeType)" end' "$out" | sort
}

log "a) What-if contra el estado actual"
JSON_BEFORE="$EVIDENCE_DIR/04-what-if-antes-${TS}.json"
DIFF_BEFORE="$(whatif_diffs "$JSON_BEFORE")"
jq -r '.changes | group_by(.changeType) | .[] | "\(.[0].changeType): \(length)"' "$JSON_BEFORE"

if [[ -z "$DIFF_BEFORE" ]]; then
  echo "OK: 0 diferencias. El estado real coincide con el código."
  WHATIF_RESULT="PASS"
else
  echo "Diferencias informadas por what-if (recurso | propiedad):"
  echo "$DIFF_BEFORE" | sed 's/^/   /'
  WHATIF_RESULT="PENDIENTE (requiere --redesplegar para clasificarlas)"
fi

INVENTORY_RESULT="NO EJECUTADO"
if $REDEPLOY; then
  log "b) Redespliegue idempotente de la misma plantilla"
  BEFORE="$(inventory)"
  az deployment group create -g "$RESOURCE_GROUP" -n "az400-${ENVIRONMENT}-redeploy-${TS}" \
    --parameters "$PARAMS_FILE" -o none
  AFTER="$(inventory)"
  echo "Recursos del entorno antes: $(echo "$BEFORE" | grep -c .) · después: $(echo "$AFTER" | grep -c .)"
  if diff <(echo "$BEFORE") <(echo "$AFTER"); then
    echo "OK: inventario idéntico tras redesplegar (sin duplicados ni pérdidas)."
    INVENTORY_RESULT="PASS"
  else
    INVENTORY_RESULT="FAIL"
  fi

  if [[ -n "$DIFF_BEFORE" ]]; then
    log "c) What-if después de redesplegar"
    JSON_AFTER="$EVIDENCE_DIR/04-what-if-despues-${TS}.json"
    DIFF_AFTER="$(whatif_diffs "$JSON_AFTER")"
    if [[ "$DIFF_BEFORE" == "$DIFF_AFTER" ]]; then
      echo "Las mismas diferencias persisten después de aplicar el código:"
      echo "son RUIDO de what-if (propiedades calculadas por Azure), no cambios reales."
      WHATIF_RESULT="PASS (solo ruido de what-if)"
    else
      echo "Las diferencias cambiaron tras redesplegar:"
      diff <(echo "$DIFF_BEFORE") <(echo "$DIFF_AFTER") || true
      WHATIF_RESULT="REVISAR"
    fi
  fi
fi

log "RESUMEN"
printf '%-38s %s\n' "Estado real coincide con el código:" "$WHATIF_RESULT"
printf '%-38s %s\n' "Inventario idéntico al redesplegar:" "$INVENTORY_RESULT"
