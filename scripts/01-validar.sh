#!/usr/bin/env bash
# Paso 1 · Validación: compila, aplica el linter y valida contra Azure Resource
# Manager sin crear recursos.
# Uso: ./scripts/01-validar.sh [dev|test]
source "$(dirname "$0")/common.sh" "$@"
require_login
require_password
start_log "01-validacion"
header "VALIDACIÓN DE LA PLANTILLA"

log "1/5 Versiones de herramientas"
az version --query '"azure-cli"' -o tsv | sed 's/^/azure-cli /'
az bicep version

log "2/5 Compilación Bicep -> ARM JSON (bicep build)"
az bicep build --file "$TEMPLATE_FILE" --outdir "$REPO_ROOT/build"
echo "OK: build/main.json generado ($(wc -c < "$REPO_ROOT/build/main.json") bytes)"

log "3/5 Linter (bicep lint) sobre plantilla principal y módulos"
az bicep lint --file "$TEMPLATE_FILE"
for module in "$REPO_ROOT"/bicep/modules/*.bicep; do
  az bicep lint --file "$module"
  echo "OK: $(basename "$module")"
done

log "4/5 Compilación del archivo de parámetros ($(basename "$PARAMS_FILE"))"
az bicep build-params --file "$PARAMS_FILE" --stdout > /dev/null
echo "OK: parámetros válidos para el entorno '$ENVIRONMENT'"

log "5/5 Validación preliminar en Azure (az deployment group validate)"
ensure_rg
az deployment group validate \
  --resource-group "$RESOURCE_GROUP" \
  --parameters "$PARAMS_FILE" \
  --query "{Estado:properties.provisioningState, Modo:properties.mode}" -o table

log "RESULTADO: VALIDACIÓN SUPERADA · log en ${LOG_FILE#"$REPO_ROOT"/}"
