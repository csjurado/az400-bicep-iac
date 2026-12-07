# Guía y checklist de evidencias

Los scripts generan automáticamente los logs (`.log`) y resultados (`.json`) en esta carpeta:

```text
docs/evidencias/
├── dev/            # 01-validacion, 02-what-if, 03-despliegue, 03-outputs, 04-reproducibilidad
├── test/           # despliegue del segundo entorno
├── comparacion/    # 05-comparacion-dev-vs-test
└── capturas/       # capturas de pantalla E01…E11
```

Antes de empezar, en Cloud Shell: `export LOCATION=northcentralus` (región permitida en Azure for Students). Si se trabaja en un laboratorio con grupo asignado, además `export RESOURCE_GROUP=<RG_LAB>`.

Las capturas se guardan en `capturas/` con el nombre indicado. Conviene que en cada captura se vea la fecha/hora y, en el portal, el nombre del grupo de recursos.

## Checklist

| ✔ | Id | Qué demostrar | Cómo obtenerlo | Captura |
|---|---|---|---|---|
| ☐ | **E01** | Laboratorio AZ-400 realizado | Pantalla final del laboratorio en Skillable / pipeline del laboratorio en verde | `E01-laboratorio.png` |
| ☐ | **E02** | La plantilla compila, pasa el linter y ARM la valida | `./scripts/01-validar.sh dev` → termina en **VALIDACIÓN SUPERADA** | `E02-validacion.png` |
| ☐ | **E03** | Revisión de cambios previstos antes de desplegar | `./scripts/02-what-if.sh dev` → todos los recursos en `Create` | `E03-what-if.png` |
| ☐ | **E04a** | Despliegue por CLI con confirmación | `./scripts/03-desplegar.sh dev` → responder `y` al what-if; estado `Succeeded` | `E04a-despliegue-cli.png` |
| ☐ | **E04b** | Recursos en el portal | Portal → `rg-az400-bicep-dev` → vista de recursos con etiquetas | `E04b-portal-recursos.png` |
| ☐ | **E04c** | Historial de despliegues | Portal → grupo de recursos → *Deployments* (`az400-dev-…` y sus módulos) | `E04c-portal-deployments.png` |
| ☐ | **E05** | Idempotencia | `./scripts/04-verificar-reproducibilidad.sh dev --redesplegar` → `What-if: PASS` e `Inventario: PASS` | `E05-reproducibilidad.png` |
| ☐ | **E06** | Mismo código en otro entorno | `./scripts/03-desplegar.sh test` | `E06-despliegue-test.png` |
| ☐ | **E07** | Entornos equivalentes | `./scripts/05-comparar-entornos.sh dev test` → **RESULTADO: PASS** | `E07-comparacion.png` |
| ☐ | **E08** | Cambio gestionado y revisado | Ver procedimiento abajo → what-if muestra solo `Modify` en etiquetas | `E08-cambio-what-if.png` |
| ☐ | **E09** | CI en GitHub | Pestaña *Actions* → workflow `bicep-iac` con el job **Validar** en verde | `E09-github-actions.png` |
| ☐ | **E10** | Historial y etiqueta | `git log --oneline --graph --decorate` mostrando `tag: Jurado_Carlos_Tarea1` | `E10-git-log.png` |
| ☐ | **E11a** | Refactor sin impacto (snapshot) | Renombrar una variable en `main.bicep` → `snapshot.ps1 -Modo validate` → OK | `E11a-snapshot-refactor.png` |
| ☐ | **E11b** | Cambio real detectado (snapshot) | `storageSku` de test a `Standard_GRS` → `validate` muestra `~ sku.name` → revertir | `E11b-snapshot-cambio.png` |

## E08 · Procedimiento del cambio controlado

Ejemplo: agregar la etiqueta `costCenter` al entorno dev.

```bash
git switch -c feature/etiqueta-costcenter

# En parameters/dev.bicepparam, dentro de "param tags", agregar:
#   costCenter: 'DIPLOMADO'

./scripts/01-validar.sh dev
./scripts/02-what-if.sh dev     # Esperado: ~ Modify en cada recurso, solo en tags.costCenter

git add parameters/dev.bicepparam
git commit -m "feat(params): etiqueta costCenter en dev"
git switch main
git merge --no-ff feature/etiqueta-costcenter -m "Merge branch 'feature/etiqueta-costcenter'"

./scripts/03-desplegar.sh dev
./scripts/04-verificar-reproducibilidad.sh dev   # Vuelve a NoChange
```

## Al terminar

```bash
git add docs/evidencias
git commit -m "docs(evidencias): logs y capturas de validación, despliegue y reproducibilidad"
git tag -a Jurado_Carlos_Tarea1 -m "Entrega Tarea 1 - IaC con Bicep"
git push origin main --tags
```

> Los logs no contienen la contraseña: se pasa como `securestring` y la CLI no la imprime. Revisa igualmente los archivos antes de subirlos.
