#!/usr/bin/env bash
# Paso 0 (local, sin Azure) · Bicep snapshot.
#   overwrite -> genera la referencia parameters/<entorno>.snapshot.json
#   validate  -> compara el código actual con la referencia (refactor seguro /
#                detección de cambios reales antes de desplegar)
# Usa un contexto ficticio y fijo para que el resultado sea determinista.
# Uso: bash scripts/06-snapshot.sh [validate|overwrite] [dev|test|all]
set -euo pipefail
MODE="${1:-validate}"
TARGET="${2:-all}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

BICEP="$(command -v bicep || echo "$HOME/.azure/bin/bicep")"
[[ -x "$BICEP" ]] || { echo "ERROR: Bicep no encontrado (az bicep install)"; exit 1; }
"$BICEP" --version

export VM_ADMIN_PASSWORD="${VM_ADMIN_PASSWORD:-Snapshot-NoSeDespliega-1!}"   # no aparece en el snapshot
unset RDP_SOURCE_IP

CTX=(--subscription-id 00000000-0000-0000-0000-000000000000
     --resource-group rg-az400-snapshot
     --location eastus)

if [[ "$TARGET" == "all" ]]; then ENVS=(dev test); else ENVS=("$TARGET"); fi
FAILED=0
for env in "${ENVS[@]}"; do
  printf '\n==> snapshot %s: %s\n' "$MODE" "$env"
  if "$BICEP" snapshot "$REPO_ROOT/parameters/${env}.bicepparam" --mode "$MODE" "${CTX[@]}"; then
    echo "OK: $env"
  else
    echo "ATENCIÓN: $env tiene diferencias respecto a la referencia"
    FAILED=1
  fi
done
exit "$FAILED"
