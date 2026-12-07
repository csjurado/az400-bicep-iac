<#
.SYNOPSIS
  Bicep snapshot local (sin Azure): genera la referencia (overwrite) o compara
  el codigo actual contra ella (validate).

.DESCRIPTION
  El snapshot es una "fotografia" de la infraestructura prevista a partir de
  la plantilla y sus parametros. Sirve para comprobar que un refactor no cambia
  lo que se desplegara, y para detectar cambios reales (p. ej. LRS -> GRS)
  antes de llegar a Azure. Usa un contexto ficticio y fijo para que el
  resultado sea determinista. No es una copia de seguridad ni consulta el
  estado real en Azure (para eso esta what-if).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\scripts\snapshot.ps1 -Modo overwrite
  powershell -ExecutionPolicy Bypass -File .\scripts\snapshot.ps1 -Modo validate -Entorno dev
#>
param(
  [ValidateSet('dev', 'test', 'all')] [string]$Entorno = 'all',
  [ValidateSet('overwrite', 'validate')] [string]$Modo = 'validate'
)

$repo = Split-Path -Parent $PSScriptRoot

# Contexto ficticio (no se conecta a Azure; solo da nombres e ids deterministas)
$ctx = @(
  '--subscription-id', '00000000-0000-0000-0000-000000000000',
  '--resource-group', 'rg-az400-snapshot',
  '--location', 'eastus'
)

$bicep = (Get-Command bicep -ErrorAction SilentlyContinue).Source
if (-not $bicep) { $bicep = Join-Path $env:USERPROFILE '.azure\bin\bicep.exe' }
if (-not (Test-Path $bicep)) { Write-Error 'No se encontro Bicep. Ejecuta: az bicep install'; exit 1 }
& $bicep --version

# Valores fijos para las variables de entorno que leen los .bicepparam.
# La contrasena NO se escribe en el snapshot (es securestring).
$prevPwd = $env:VM_ADMIN_PASSWORD
$prevIp = $env:RDP_SOURCE_IP
if (-not $env:VM_ADMIN_PASSWORD) { $env:VM_ADMIN_PASSWORD = 'Snapshot-NoSeDespliega-1!' }
Remove-Item Env:RDP_SOURCE_IP -ErrorAction SilentlyContinue

$entornos = if ($Entorno -eq 'all') { @('dev', 'test') } else { @($Entorno) }
$diferencias = 0

foreach ($e in $entornos) {
  $paramFile = Join-Path $repo "parameters\$e.bicepparam"
  Write-Host "`n==> snapshot $Modo : $e" -ForegroundColor Cyan
  & $bicep snapshot $paramFile --mode $Modo @ctx
  if ($LASTEXITCODE -eq 0) {
    if ($Modo -eq 'overwrite') { Write-Host "OK: referencia generada en parameters\$e.snapshot.json" -ForegroundColor Green }
    else { Write-Host "OK: $e sin cambios respecto a la referencia" -ForegroundColor Green }
  } else {
    Write-Host "ATENCION: $e tiene diferencias. Revisar si el cambio esta autorizado." -ForegroundColor Yellow
    $diferencias++
  }
}

$env:VM_ADMIN_PASSWORD = $prevPwd
if ($prevIp) { $env:RDP_SOURCE_IP = $prevIp }

if ($diferencias -gt 0) { exit 1 }
