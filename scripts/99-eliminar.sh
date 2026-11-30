#!/usr/bin/env bash
# Limpieza: elimina el grupo de recursos del entorno (pide confirmación).
# Uso: ./scripts/99-eliminar.sh [dev|test]
source "$(dirname "$0")/common.sh" "$@"
require_login

echo "Se eliminará el grupo '$RESOURCE_GROUP' y TODOS sus recursos. No se puede deshacer."
read -r -p "Escribe el nombre del grupo para confirmar: " CONFIRM
[[ "$CONFIRM" == "$RESOURCE_GROUP" ]] || { echo "Cancelado."; exit 0; }

az group delete --name "$RESOURCE_GROUP" --yes --no-wait
echo "Eliminación de '$RESOURCE_GROUP' iniciada (se completa en segundo plano)."
