param(
    [string]$MetabaseUrl  = "",
    [string]$MetabaseUser = "",
    [string]$DbName       = "",
    [string]$SourceDir    = "C:\repos\metabase-template\source",
    [string]$VenvPython   = "C:\repos\metabase-template\.venv\Scripts\python.exe",
    [string]$ScriptPath   = "C:\repos\metabase-template\scripts\bootstrap_template.py",
    [switch]$DryRun
)

Write-Host "======================================="
Write-Host " APPLY TEMPLATE SEMANTICO"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se ejecuta bootstrap_template.py."
    Write-Host ""
    Write-Host "--- PLAN DE EJECUCION ---"
    Write-Host "  [1] Verificar Python venv    : $VenvPython"
    Write-Host "  [2] Verificar script         : $ScriptPath"
    Write-Host "  [3] Verificar source CSVs    : $SourceDir"
    Write-Host "  [4] GET <MetabaseUrl>/api/health"
    Write-Host "  [5] Ejecutar bootstrap_template.py:"
    Write-Host "       --url       $(if ($MetabaseUrl)  { $MetabaseUrl }  else { '<se solicitara>' })"
    Write-Host "       --user      $(if ($MetabaseUser) { $MetabaseUser } else { '<se solicitara>' })"
    Write-Host "       --password  <se solicitara>"
    Write-Host "       --db-name   $(if ($DbName)       { $DbName }       else { '<se solicitara>' })"
    Write-Host "       --source-dir $SourceDir"
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: DRYRUN completado"
    Write-Host "======================================="
    exit 0
}

# Recolectar parametros requeridos
if ([string]::IsNullOrWhiteSpace($MetabaseUrl)) {
    $MetabaseUrl = Read-Host "  URL Metabase cliente (ej: http://10.10.1.50:3000)"
    if ([string]::IsNullOrWhiteSpace($MetabaseUrl)) { Write-Host "ERROR: -MetabaseUrl requerido."; exit 1 }
}

if ([string]::IsNullOrWhiteSpace($MetabaseUser)) {
    $MetabaseUser = Read-Host "  Usuario admin Metabase (email)"
    if ([string]::IsNullOrWhiteSpace($MetabaseUser)) { Write-Host "ERROR: -MetabaseUser requerido."; exit 1 }
}

if ([string]::IsNullOrWhiteSpace($DbName)) {
    $DbName = Read-Host "  Nombre base de datos en Metabase (ej: RobleERP Demo)"
    if ([string]::IsNullOrWhiteSpace($DbName)) { Write-Host "ERROR: -DbName requerido."; exit 1 }
}

$MbPassSec = Read-Host "  Password admin Metabase" -AsSecureString
$MbPass    = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
                 [Runtime.InteropServices.Marshal]::SecureStringToBSTR($MbPassSec))

Write-Host ""
Write-Host "  MetabaseUrl : $MetabaseUrl"
Write-Host "  MetabaseUser: $MetabaseUser"
Write-Host "  DbName      : $DbName"
Write-Host "  SourceDir   : $SourceDir"
Write-Host ""

# Verificar dependencias locales
if (-not (Test-Path $VenvPython)) {
    Write-Host "FAIL: Python venv no encontrado en $VenvPython"
    Write-Host "  Inicializar con: cd C:\repos\metabase-template ; python -m venv .venv ; .venv\Scripts\pip install -r scripts\requirements.txt"
    exit 1
}

if (-not (Test-Path $ScriptPath)) {
    Write-Host "FAIL: bootstrap_template.py no encontrado en $ScriptPath"
    Write-Host "  Hacer git pull en C:\repos\metabase-template"
    exit 1
}

if (-not (Test-Path $SourceDir)) {
    Write-Host "FAIL: source dir no encontrado en $SourceDir"
    exit 1
}

# Verificar health del Metabase cliente
Write-Host "Verificando conectividad con $MetabaseUrl/api/health ..."
try {
    $health = Invoke-RestMethod -Uri "$MetabaseUrl/api/health" -Method GET -TimeoutSec 10
    if ($health.status -eq "ok") {
        Write-Host "  PASS: /api/health = ok"
    } else {
        Write-Host "  WARN: /api/health respondio pero status = $($health.status)"
    }
} catch {
    Write-Host "FAIL: No se pudo conectar a $MetabaseUrl"
    Write-Host "  $($_.Exception.Message)"
    Write-Host "  Verificar conectividad de red desde server-erp-prue hacia el cliente."
    $MbPass = $null
    exit 1
}

Write-Host ""
Write-Host "Ejecutando bootstrap_template.py..."
Write-Host ""

& $VenvPython $ScriptPath `
    --url         $MetabaseUrl `
    --user        $MetabaseUser `
    --password    $MbPass `
    "--db-name"   $DbName `
    --source-dir  $SourceDir

$exitCode = $LASTEXITCODE
$MbPass   = $null

if ($exitCode -ne 0) {
    Write-Host ""
    Write-Host "FAIL: bootstrap_template.py termino con error (exit $exitCode)."
    Write-Host "  Revisar output arriba: tablas/campos no encontrados en Metabase."
    exit 1
}

Write-Host ""
Write-Host "======================================="
Write-Host " RESULTADO FINAL: PASS"
Write-Host "======================================="
Write-Host ""
Write-Host "Template aplicado a: $MetabaseUrl"
Write-Host ""
Write-Host "Validar visualmente en Metabase:"
Write-Host "  - Tablas con display_name correcto"
Write-Host "  - Campos con descripcion y tipo semantico"
Write-Host "  - Remappings activos en campos categoricos"
Write-Host ""
Write-Host "Registrar evidencia en progress/current.md."
