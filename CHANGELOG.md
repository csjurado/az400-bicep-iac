# Changelog

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/).

## [1.1.0] - Validación local con Bicep snapshot

### Añadido
- `scripts/snapshot.ps1` (Windows) y `scripts/06-snapshot.sh` (Linux/CI) para generar y validar snapshots sin Azure.
- Referencias `parameters/dev.snapshot.json` y `parameters/test.snapshot.json` versionadas.
- Paso de validación de snapshot en el workflow de CI.

### Cambiado
- Región por defecto `northcentralus`: la política de Azure for Students no permite `eastus`.

## [1.0.1] - Ajustes al entorno del laboratorio

### Corregido
- `99-eliminar.sh` ya no borra el grupo de recursos: elimina solo los recursos del entorno (etiqueta `environment`).
- `05-comparar-entornos.sh` y `04-verificar-reproducibilidad.sh` filtran por etiqueta `environment`, válidos con un único grupo asignado.
- El workflow se ejecuta en cada push (se retiró el filtro `paths`, que impedía la ejecución en el primer push).

## [1.0.0] - Tarea 1

### Añadido
- Plantilla base `simple-windows-vm` del laboratorio AZ-400.
- Módulo reutilizable `storage.bicep` consumido por la plantilla principal (ejercicio del laboratorio).
- Módulos `network.bicep` y `vm.bicep`; `main.bicep` como orquestador.
- Parámetros por entorno (`dev`, `test`) en formato `.bicepparam`, con secretos leídos de variables de entorno.
- `bicepconfig.json` con reglas de seguridad del linter como error.
- Scripts de validación, what-if, despliegue, verificación de reproducibilidad, comparación de entornos y limpieza, con generación automática de evidencias.
- Workflow de GitHub Actions (validar → what-if → desplegar con aprobación) y pipeline equivalente de Azure DevOps.
- Documentación de estructura, configuración, gestión de cambios y guía de evidencias.

### Cambiado
- Cuenta de almacenamiento de `Storage` (v1) a `StorageV2` con TLS 1.2, solo HTTPS y sin acceso público a blobs.
- Nombres de recursos fijos del laboratorio (`MyVNET`, `myVMNic`…) reemplazados por nombres deterministas por entorno.
