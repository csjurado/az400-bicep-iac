# AZ-400 · Infraestructura como Código con Bicep

**Autor:** Carlos Jurado · **Actividad:** Tarea 1 (individual) · **Etiqueta de entrega:** `Jurado_Carlos_Tarea1`

Solución de Infraestructura como Código (IaC) desarrollada a partir del laboratorio AZ-400 **Deployments using Azure Bicep templates**. Partiendo de la plantilla `simple-windows-vm` del laboratorio, la solución evoluciona a una arquitectura **modular, parametrizada por entorno, validada, revisada con *what-if* antes de desplegar y verificada como reproducible**, con todo el proceso gestionado en Git y documentado con evidencias.

---

## Contenido

1. [Arquitectura desplegada](#1-arquitectura-desplegada)
2. [Relación con el laboratorio AZ-400](#2-relación-con-el-laboratorio-az-400)
3. [Estructura de la solución](#3-estructura-de-la-solución)
4. [Configuración utilizada](#4-configuración-utilizada)
5. [Flujo de trabajo: validar → revisar → desplegar → verificar](#5-flujo-de-trabajo)
6. [Gestión de cambios con Git](#6-gestión-de-cambios-con-git)
7. [Evidencias](#7-evidencias)
8. [Reproducibilidad](#8-reproducibilidad)
9. [Seguridad](#9-seguridad)
10. [Limpieza](#10-limpieza)

---

## 1. Arquitectura desplegada

```mermaid
flowchart LR
    subgraph RG["Grupo de recursos rg-az400-bicep-{entorno}"]
        ST[("Storage Account<br/>staz400{env}{hash}<br/>(boot diagnostics)")]
        subgraph NET["modules/network.bicep"]
            NSG["NSG<br/>nsg-az400-{env}<br/>RDP 3389"]
            VNET["VNet vnet-az400-{env}<br/>subred snet-default"]
            PIP["IP pública Standard<br/>pip-az400-{env}"]
        end
        subgraph CMP["modules/vm.bicep"]
            NIC["NIC nic-az400-{env}"]
            VM["VM Windows Server 2022<br/>vmaz400{env}"]
        end
    end
    NSG --> VNET --> NIC
    PIP --> NIC --> VM
    ST -. storageUri .-> VM
```

| Recurso | Módulo | Nombre (dev) |
|---|---|---|
| Cuenta de almacenamiento (StorageV2, TLS 1.2, sin acceso público a blobs) | `storage.bicep` | `staz400dev<hash>` |
| Grupo de seguridad de red con regla RDP | `network.bicep` | `nsg-az400-dev` |
| Red virtual + subred | `network.bicep` | `vnet-az400-dev` / `snet-default` |
| IP pública Standard estática con DNS | `network.bicep` | `pip-az400-dev` |
| Interfaz de red | `vm.bicep` | `nic-az400-dev` |
| Máquina virtual Windows Server 2022 + disco SSD | `vm.bicep` | `vmaz400dev` |

## 2. Relación con el laboratorio AZ-400

| Paso del laboratorio | Dónde quedó en el repositorio | Commit |
|---|---|---|
| Crear la plantilla Bicep `simple-windows-vm` | `bicep/main.bicep` (versión inicial) | `feat(bicep): plantilla base simple-windows-vm…` |
| Crear un módulo reutilizable de almacenamiento | `bicep/modules/storage.bicep` | `feat(bicep): módulo storage reutilizable…` |
| Modificar la plantilla principal para consumir el módulo | `bicep/main.bicep` → `module storage` | mismo commit |
| Desplegar con un pipeline YAML | `pipelines/azure-pipelines.yml` (Azure DevOps) y `.github/workflows/bicep-iac.yml` (GitHub Actions) | `ci: workflow de GitHub Actions…` |

**Extensiones sobre el laboratorio:** modularización completa (red y cómputo), parámetros por entorno con `.bicepparam`, secretos fuera del código, reglas de linter como error, revisión obligatoria con *what-if*, scripts que generan evidencias automáticamente y verificación de idempotencia y de reproducibilidad entre entornos.

## 3. Estructura de la solución

```text
az400-bicep-iac/
├── bicep/
│   ├── main.bicep              # Orquestador: parámetros, nombres, etiquetas y módulos
│   ├── bicepconfig.json        # Reglas del linter (seguridad = error)
│   └── modules/
│       ├── storage.bicep       # Cuenta de almacenamiento (módulo del laboratorio)
│       ├── network.bicep       # NSG, VNet/subred, IP pública
│       └── vm.bicep            # NIC y VM Windows con boot diagnostics
├── parameters/
│   ├── dev.bicepparam          # Configuración del entorno dev
│   ├── test.bicepparam         # Configuración del entorno test (misma plantilla)
│   └── *.snapshot.json         # Referencias de bicep snapshot (versionadas)
├── scripts/
│   ├── common.sh               # Variables comunes y registro de evidencias
│   ├── 01-validar.sh           # build + lint + build-params + validate en ARM
│   ├── 02-what-if.sh           # Revisión de cambios previstos
│   ├── 03-desplegar.sh         # Despliegue con confirmación what-if
│   ├── 04-verificar-reproducibilidad.sh  # What-if post despliegue + redespliegue
│   ├── 05-comparar-entornos.sh # Compara dev vs test
│   ├── 06-snapshot.sh          # Snapshot local (Linux/CI)
│   ├── snapshot.ps1            # Snapshot local (Windows)
│   └── 99-eliminar.sh          # Limpieza con confirmación
├── .github/workflows/
│   └── bicep-iac.yml           # CI/CD: validar → what-if → desplegar (aprobación)
├── pipelines/
│   └── azure-pipelines.yml     # Pipeline equivalente del laboratorio (Azure DevOps)
├── docs/
│   └── evidencias/             # Logs generados por los scripts + capturas
│       └── README.md           # Guía y checklist de evidencias
├── CHANGELOG.md
└── README.md
```

**Principio de diseño:** *una sola plantilla, varios archivos de parámetros*. El código (`bicep/`) describe **qué** se despliega; la configuración (`parameters/`) describe **cómo** se despliega en cada entorno; los scripts (`scripts/`) estandarizan **el proceso** y dejan evidencia.

## 4. Configuración utilizada

### 4.1 Requisitos

| Herramienta | Versión probada | Nota |
|---|---|---|
| Azure CLI | 2.6x o superior | Incluido en Azure Cloud Shell |
| Bicep CLI | 0.49.2 | `az bicep install` / `az bicep upgrade` |
| jq | 1.6+ | Incluido en Cloud Shell |
| Git | 2.x | |

### 4.2 Parámetros de la plantilla (`bicep/main.bicep`)

| Parámetro | Tipo | Por defecto | dev | test | Descripción |
|---|---|---|---|---|---|
| `environment` | string (`dev`/`test`/`prod`) | — | `dev` | `test` | Entorno; forma parte de los nombres |
| `workload` | string (3-8) | `az400` | `az400` | `az400` | Nombre corto de la carga |
| `location` | string | región del RG | — | — | Región de los recursos |
| `storageSku` | string | `Standard_LRS` | `Standard_LRS` | `Standard_LRS` | Replicación del almacenamiento |
| `deployVm` | bool | `true` | `true` | `true` | `false` despliega solo almacenamiento (sandbox sin cuota de VM) |
| `vmSize` | string | `Standard_B2s` | `Standard_B2s` | `Standard_B2s` | Tamaño de la VM |
| `OSVersion` | string | `2022-datacenter-azure-edition` | ídem | ídem | Imagen de Windows Server |
| `adminUsername` | string | — | `azureadmin` | `azureadmin` | Usuario administrador |
| `adminPassword` | **securestring** (≥12) | — | `$VM_ADMIN_PASSWORD` | `$VM_ADMIN_PASSWORD` | Nunca se versiona |
| `vnetAddressPrefix` | string | `10.0.0.0/16` | `10.10.0.0/16` | `10.20.0.0/16` | Espacio de la VNet |
| `subnetAddressPrefix` | string | `10.0.0.0/24` | `10.10.1.0/24` | `10.20.1.0/24` | Subred |
| `rdpSourceAddressPrefix` | string | `*` | `$RDP_SOURCE_IP` o `*` | ídem | Origen permitido para RDP |
| `tags` | object | `{}` | owner/course/task | ídem | Se combinan con las etiquetas comunes |

### 4.3 Variables de entorno de los scripts

| Variable | Obligatoria | Por defecto | Uso |
|---|---|---|---|
| `VM_ADMIN_PASSWORD` | Sí | — | Contraseña de la VM (leída por `readEnvironmentVariable`) |
| `RDP_SOURCE_IP` | No | `*` | Restringir RDP a tu IP, p. ej. `200.x.x.x/32` |
| `LOCATION` | No | `northcentralus` | Región del grupo de recursos. La suscripción *Azure for Students* solo permite `northcentralus`, `canadacentral`, `spaincentral`, `belgiumcentral` y `chilecentral` (política *Allowed resource deployment regions*) |
| `RESOURCE_GROUP` | No | `rg-az400-bicep-<entorno>` | Con suscripción propia se crea un grupo por entorno. En un laboratorio con grupo asignado, usar ese grupo (`<RG_LAB>`): dev y test conviven sin colisiones porque nombres y etiquetas incluyen el entorno |

### 4.4 Convención de nombres y etiquetas

- Prefijo: `<workload>-<entorno>` → `az400-dev`.
- Recursos: `nsg-`, `vnet-`, `pip-`, `nic-`, `osdisk-` + prefijo; VM `vm<workload><entorno>` (≤ 15 caracteres).
- Almacenamiento: `st<workload><entorno><uniqueString(rg)>` recortado a 24 caracteres.
- Etiquetas comunes en todos los recursos: `environment`, `workload`, `managedBy=bicep`, `source=az400-bicep-iac` + las del archivo de parámetros.

## 5. Flujo de trabajo

```mermaid
flowchart LR
    A[Cambio en rama] --> B[01 Validar<br/>build · lint · validate]
    B --> C[02 What-if<br/>revisar cambios]
    C -->|aprobado| D[03 Desplegar]
    D --> E[04 Verificar<br/>what-if = NoChange]
    E --> F[05 Comparar<br/>dev vs test]
```

Ejecución en **Azure Cloud Shell (Bash)** con la suscripción del laboratorio:

```bash
git clone https://github.com/<tu-usuario>/az400-bicep-iac.git
cd az400-bicep-iac
chmod +x scripts/*.sh

export LOCATION=northcentralus                      # región permitida en Azure for Students
read -s -p "Password VM: " VM_ADMIN_PASSWORD && export VM_ADMIN_PASSWORD
export RDP_SOURCE_IP="$(curl -s ifconfig.me)/32"   # opcional

./scripts/01-validar.sh dev                      # 1. Validación
./scripts/02-what-if.sh dev                      # 2. Revisión de cambios previstos
./scripts/03-desplegar.sh dev                    # 3. Despliegue (muestra what-if y pide confirmación)
./scripts/04-verificar-reproducibilidad.sh dev --redesplegar   # 4. Idempotencia
./scripts/03-desplegar.sh test                   # 5a. Mismo código, otro entorno
./scripts/05-comparar-entornos.sh dev test       # 5b. Comparación
```

Cada script escribe un log con fecha, entorno, suscripción y commit en `docs/evidencias/<entorno>/`.

## 6. Gestión de cambios con Git

- **Rama principal protegida:** `main` solo recibe *merges* desde ramas de trabajo.
- **Ramas por cambio:** `feature/*`, `docs/*`, `fix/*`.
- **Commits convencionales:** `feat`, `refactor`, `ci`, `docs`, `chore`, `fix`.
- **Merge sin fast-forward (`--no-ff`)** para conservar en el historial cada unidad de cambio.
- **Revisión previa:** ningún cambio se despliega sin pasar por `01-validar.sh` y `02-what-if.sh` (o por los jobs equivalentes del workflow).
- **Etiqueta de entrega:** `Jurado_Carlos_Tarea1`.

Historial del desarrollo:

```text
*   Merge branch 'docs/documentacion'
|\
| * docs: README, configuración y guía de evidencias
|/
*   Merge branch 'feature/ci-pipeline'
| * ci: workflow de GitHub Actions y pipeline de Azure DevOps
*   Merge branch 'feature/scripts-despliegue'
| * feat(scripts): validación, what-if, despliegue, reproducibilidad y limpieza
*   Merge branch 'feature/parametrizacion-entornos'
| * feat(params): parámetros dev/test en .bicepparam
| * refactor(bicep): modularizar red y VM
*   Merge branch 'feature/modulo-storage'
| * feat(bicep): módulo storage reutilizable para boot diagnostics
*   Merge branch 'feature/plantilla-base-lab'
| * feat(bicep): plantilla base simple-windows-vm del laboratorio AZ-400
* chore: estructura inicial del repositorio y .gitignore
```

Procedimiento para un cambio de infraestructura (ver evidencia **E08**):

```bash
git switch -c feature/<cambio>
# editar bicep/ o parameters/
./scripts/01-validar.sh dev
./scripts/02-what-if.sh dev          # confirmar que SOLO cambia lo esperado
git commit -am "feat: <descripción>"
git switch main && git merge --no-ff feature/<cambio>
./scripts/03-desplegar.sh dev
git push origin main
```

## 7. Evidencias

La guía completa (qué capturar, con qué comando y dónde guardarlo) está en [`docs/evidencias/README.md`](docs/evidencias/README.md).

| Id | Evidencia | Archivo |
|---|---|---|
| E01 | Laboratorio AZ-400 completado | `docs/evidencias/capturas/E01-laboratorio.png` |
| E02 | Validación: build + lint + validate | `docs/evidencias/dev/01-validacion-*.log` · `capturas/E02-validacion.png` |
| E03 | What-if antes del primer despliegue | `docs/evidencias/dev/02-what-if-*.log/.json` · `capturas/E03-what-if.png` |
| E04 | Despliegue exitoso (CLI + portal) | `docs/evidencias/dev/03-despliegue-*.log` · `capturas/E04-*.png` |
| E05 | Idempotencia: what-if sin cambios + redespliegue | `docs/evidencias/dev/04-reproducibilidad-*.log` · `capturas/E05-reproducibilidad.png` |
| E06 | Reproducibilidad en entorno test | `docs/evidencias/test/03-despliegue-*.log` |
| E07 | Comparación dev vs test | `docs/evidencias/comparacion/05-*.log` · `capturas/E07-comparacion.png` |
| E08 | Cambio controlado revisado con what-if | `capturas/E08-cambio-what-if.png` |
| E09 | Workflow de GitHub Actions en verde | `capturas/E09-github-actions.png` |
| E10 | Historial Git y etiqueta de entrega | `capturas/E10-git-log.png` |
| E11 | Snapshot local: refactor sin cambios y cambio real detectado | `capturas/E11a-snapshot-refactor.png` · `capturas/E11b-snapshot-cambio.png` |

## 7.1 Validación local con Bicep snapshot (sin Azure)

`bicep snapshot` genera una "fotografía" de la infraestructura prevista a partir de la plantilla y de cada archivo de parámetros, y la guarda en `parameters/<entorno>.snapshot.json`, que sí se versiona. Después, cualquier cambio de código se compara con esa referencia **antes** de hacer commit o desplegar:

| Situación | Resultado de `validate` | Decisión |
|---|---|---|
| Refactor (renombrar variables, extraer módulos) | Sin diferencias | Continuar: la infraestructura es equivalente |
| Cambio real (p. ej. `Standard_LRS` → `Standard_GRS`) | Muestra la diferencia (`~ sku.name`) | Revisar impacto y costo. Si se aprueba, regenerar la referencia con `overwrite`; si no, revertir |
| Diferencia que nadie solicitó | Muestra la diferencia | Investigar antes de aplicar |

```powershell
# Windows (PowerShell)
powershell -ExecutionPolicy Bypass -File .\scripts\snapshot.ps1 -Modo overwrite   # referencia base
powershell -ExecutionPolicy Bypass -File .\scripts\snapshot.ps1 -Modo validate    # comparar
```
```bash
# Linux / Cloud Shell / CI
bash scripts/06-snapshot.sh overwrite
bash scripts/06-snapshot.sh validate
```

Usa un contexto ficticio y fijo (suscripción `00000000-…`, grupo `rg-az400-snapshot`, `eastus`) para que el resultado sea determinista. La contraseña no aparece en el snapshot. El snapshot **no** es una copia de seguridad ni consulta el estado real de Azure: para eso está *what-if*. La referencia nunca se sobrescribe automáticamente, solo cuando un cambio se aprueba.

## 8. Reproducibilidad

La solución es reproducible porque:

1. **Nombres deterministas.** Se derivan de `workload`, `environment` y `uniqueString(resourceGroup().id)`: el mismo grupo produce siempre los mismos nombres y otro grupo produce nombres distintos, sin colisiones globales.
2. **Despliegue declarativo e incremental.** ARM compara el estado deseado con el real; redesplegar sin cambios no crea ni duplica recursos (verificado con `04-verificar-reproducibilidad.sh --redesplegar`).
3. **What-if post-despliegue = `NoChange`.** Demuestra que el código describe exactamente lo que existe en Azure.
4. **Misma plantilla, otro entorno.** `test` se crea solo cambiando el archivo de parámetros; `05-comparar-entornos.sh` confirma que ambos entornos tienen los mismos tipos y cantidad de recursos.
5. **Versionado.** Cada log registra el commit Git con el que se ejecutó, por lo que cualquier despliegue se puede repetir desde esa versión.

> *What-if* puede mostrar como `Modify` algunas propiedades que Azure calcula por su cuenta (p. ej. en la VM); el script las lista para distinguir ese "ruido" de cambios reales.

## 9. Seguridad

- `adminPassword` es `@secure()`, se lee de una variable de entorno o de un secreto de GitHub y **nunca** se escribe en el repositorio ni en los logs.
- `.gitignore` excluye `build/`, `*.parameters.json` y archivos `.env`.
- El linter trata como **error** las reglas de seguridad (`secure-parameter-default`, `outputs-should-not-contain-secrets`, `adminusername-should-not-be-literal`, etc.).
- RDP puede restringirse a una IP con `RDP_SOURCE_IP`; el almacenamiento exige HTTPS y TLS 1.2 y bloquea el acceso público a blobs.
- El workflow usa **OIDC** (`azure/login` con federación) y un *environment* con aprobación manual para desplegar.

## 10. Limpieza

```bash
./scripts/99-eliminar.sh dev
./scripts/99-eliminar.sh test
```

Elimina **solo** los recursos con la etiqueta `environment=<entorno>` (en orden de dependencias) y pide escribir el entorno para confirmar. **El grupo de recursos no se elimina**, conforme a la política del laboratorio. Ejecutarlo únicamente si las instrucciones del laboratorio lo permiten.
