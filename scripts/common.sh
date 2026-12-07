#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# Configuración común para todos los scripts.
# Uso interno:  source "$(dirname "$0")/common.sh" <entorno>
#
# Variables que se pueden sobrescribir antes de ejecutar:
#   LOCATION          Región (por defecto northcentralus; eastus no está permitida en Azure for Students)
#   RESOURCE_GROUP    Grupo de recursos (por defecto rg-az400-bicep-<entorno>).
#                     En el laboratorio: el grupo asignado (<RG_LAB>), compartido
#                     por dev y test; los recursos se distinguen por nombre y etiqueta.
#   VM_ADMIN_PASSWORD Contraseña de la VM (obligatoria para validar/desplegar)
#   RDP_SOURCE_IP     IP/CIDR permitida para RDP (opcional, por defecto *)
# -----------------------------------------------------------------------------
set -euo pipefail

ENVIRONMENT="${1:-${ENVIRONMENT:-dev}}"
case "$ENVIRONMENT" in
  dev|test|prod) ;;
  *) echo "ERROR: entorno '$ENVIRONMENT' no válido (dev|test|prod)"; exit 1 ;;
esac

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC2034  # usada por los scripts que hacen source
TEMPLATE_FILE="$REPO_ROOT/bicep/main.bicep"
PARAMS_FILE="$REPO_ROOT/parameters/${ENVIRONMENT}.bicepparam"
LOCATION="${LOCATION:-northcentralus}"   # región permitida por la política de Azure for Students
RESOURCE_GROUP="${RESOURCE_GROUP:-rg-az400-bicep-${ENVIRONMENT}}"
TS="$(date +%Y%m%d-%H%M%S)"
EVIDENCE_DIR="$REPO_ROOT/docs/evidencias/${ENVIRONMENT}"
mkdir -p "$EVIDENCE_DIR" "$REPO_ROOT/build"

[[ -f "$PARAMS_FILE" ]] || { echo "ERROR: no existe $PARAMS_FILE"; exit 1; }

# Envía toda la salida a pantalla (con colores) y a un log sin códigos ANSI.
start_log() {
  LOG_FILE="$EVIDENCE_DIR/${1}-${TS}.log"
  exec > >(tee >(sed -u 's/\x1b\[[0-9;]*m//g' > "$LOG_FILE")) 2>&1
}

log() { printf '\n==> %s\n' "$*"; }

header() {
  echo "################################################################"
  echo "# $1"
  echo "# Fecha (UTC):  $(date -u '+%Y-%m-%d %H:%M:%S')"
  echo "# Entorno:      $ENVIRONMENT"
  echo "# Grupo:        $RESOURCE_GROUP ($LOCATION)"
  echo "# Suscripción:  $(az account show --query name -o tsv 2>/dev/null || echo 'sin sesión')"
  echo "# Usuario:      $(az account show --query user.name -o tsv 2>/dev/null || echo 'n/a')"
  echo "# Commit Git:   $(git -C "$REPO_ROOT" rev-parse --short HEAD 2>/dev/null || echo 'n/a')"
  echo "################################################################"
}

require_password() {
  if [[ -z "${VM_ADMIN_PASSWORD:-}" ]]; then
    echo "ERROR: define la contraseña antes de ejecutar:"
    echo "       read -s -p 'Password VM: ' VM_ADMIN_PASSWORD && export VM_ADMIN_PASSWORD"
    exit 1
  fi
}

require_login() {
  az account show -o none 2>/dev/null || { echo "ERROR: ejecuta 'az login' primero"; exit 1; }
}

ensure_rg() {
  if [[ "$(az group exists --name "$RESOURCE_GROUP")" == "true" ]]; then
    echo "Grupo de recursos '$RESOURCE_GROUP' ya existe."
  else
    echo "Creando grupo de recursos '$RESOURCE_GROUP' en '$LOCATION'..."
    az group create --name "$RESOURCE_GROUP" --location "$LOCATION" \
      --tags managedBy=bicep -o table || {
        echo "ERROR: no se pudo crear '$RESOURCE_GROUP'."
        echo "       En el laboratorio usa el grupo asignado: export RESOURCE_GROUP=<RG_LAB>"
        exit 1
      }
  fi
}
