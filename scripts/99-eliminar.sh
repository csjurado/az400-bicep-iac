#!/usr/bin/env bash
# Limpieza de UN entorno: elimina solo los recursos con la etiqueta
# environment=<entorno> dentro del grupo de recursos. NO elimina el grupo
# (en el laboratorio el grupo es asignado y no debe borrarse).
# Uso: ./scripts/99-eliminar.sh [dev|test]
source "$(dirname "$0")/common.sh" "$@"
require_login

# Orden de borrado respetando dependencias (VM -> NIC -> IP/VNet -> NSG -> resto)
ORDER=(
  "Microsoft.Compute/virtualMachines"
  "Microsoft.Network/networkInterfaces"
  "Microsoft.Network/publicIPAddresses"
  "Microsoft.Network/virtualNetworks"
  "Microsoft.Network/networkSecurityGroups"
  "Microsoft.Compute/disks"
  "Microsoft.Storage/storageAccounts"
)

echo "Recursos del entorno '$ENVIRONMENT' en '$RESOURCE_GROUP':"
az resource list -g "$RESOURCE_GROUP" \
  --query "[?tags.environment=='${ENVIRONMENT}'].{Nombre:name, Tipo:type}" -o table
echo
echo "Se eliminarán SOLO estos recursos. El grupo de recursos se conserva."
read -r -p "Escribe el nombre del entorno ($ENVIRONMENT) para confirmar: " CONFIRM
[[ "$CONFIRM" == "$ENVIRONMENT" ]] || { echo "Cancelado."; exit 0; }

for type in "${ORDER[@]}"; do
  ids=$(az resource list -g "$RESOURCE_GROUP" \
        --query "[?tags.environment=='${ENVIRONMENT}' && type=='$type'].id" -o tsv)
  for id in $ids; do
    echo "Eliminando ${id##*/} ($type)..."
    az resource delete --ids "$id" -o none
  done
done

echo "Listo. Recursos restantes con environment=$ENVIRONMENT:"
az resource list -g "$RESOURCE_GROUP" --query "length([?tags.environment=='${ENVIRONMENT}'])" -o tsv
