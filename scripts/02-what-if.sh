#!/usr/bin/env bash
# Paso 2 · Revisión de cambios previstos (what-if) ANTES de desplegar.
# Muestra qué recursos se crearán (+), modificarán (~), eliminarán (-) o no
# cambiarán (=), y guarda el resultado como evidencia.
# Uso: ./scripts/02-what-if.sh [dev|test]
source "$(dirname "$0")/common.sh" "$@"
require_login
require_password
start_log "02-what-if"
header "REVISIÓN DE CAMBIOS PREVISTOS (WHAT-IF)"

ensure_rg

log "Cambios previstos (formato legible)"
az deployment group what-if \
  --resource-group "$RESOURCE_GROUP" \
  --parameters "$PARAMS_FILE"

log "Resumen por tipo de cambio"
JSON_FILE="$EVIDENCE_DIR/02-what-if-${TS}.json"
az deployment group what-if \
  --resource-group "$RESOURCE_GROUP" \
  --parameters "$PARAMS_FILE" \
  --no-pretty-print > "$JSON_FILE"

jq -r '
  [.changes[] | {tipo: .changeType, recurso: (.resourceId | split("/") | .[-2] + "/" + .[-1])}]
  | group_by(.tipo)
  | .[] | "\(.[0].tipo): \(length)\n" + (map("   - " + .recurso) | join("\n"))
' "$JSON_FILE"

log "RESULTADO: revisa los cambios antes de ejecutar 03-desplegar.sh · JSON en ${JSON_FILE#"$REPO_ROOT"/}"
