#!/usr/bin/env bash
# Paso 3 · Despliegue. Por defecto muestra el what-if y pide confirmación
# (--confirm-with-what-if). Con --yes despliega sin preguntar (uso en CI).
# Uso: ./scripts/03-desplegar.sh [dev|test] [--yes]
source "$(dirname "$0")/common.sh" "${1:-}"
AUTO_APPROVE=false
[[ "${2:-}" == "--yes" ]] && AUTO_APPROVE=true

require_login
require_password
start_log "03-despliegue"
header "DESPLIEGUE DE INFRAESTRUCTURA"

ensure_rg
DEPLOYMENT_NAME="az400-${ENVIRONMENT}-${TS}"

log "Desplegando '$DEPLOYMENT_NAME' (modo incremental)"
if $AUTO_APPROVE; then
  az deployment group create \
    --resource-group "$RESOURCE_GROUP" \
    --name "$DEPLOYMENT_NAME" \
    --parameters "$PARAMS_FILE" -o none
else
  az deployment group create \
    --resource-group "$RESOURCE_GROUP" \
    --name "$DEPLOYMENT_NAME" \
    --parameters "$PARAMS_FILE" \
    --confirm-with-what-if -o none
fi

log "Estado del despliegue"
az deployment group show -g "$RESOURCE_GROUP" -n "$DEPLOYMENT_NAME" \
  --query "{Nombre:name, Estado:properties.provisioningState, Duracion:properties.duration, Fecha:properties.timestamp}" -o table

log "Salidas (outputs) de la plantilla"
OUTPUTS_FILE="$EVIDENCE_DIR/03-outputs-${TS}.json"
az deployment group show -g "$RESOURCE_GROUP" -n "$DEPLOYMENT_NAME" \
  --query "properties.outputs" -o json | tee "$OUTPUTS_FILE"

log "Recursos presentes en el grupo"
az resource list -g "$RESOURCE_GROUP" \
  --query "sort_by([], &type)[].{Nombre:name, Tipo:type, Region:location}" -o table

log "RESULTADO: DESPLIEGUE COMPLETADO · log en ${LOG_FILE#"$REPO_ROOT"/}"
