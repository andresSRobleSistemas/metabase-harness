param(
    [string]$ClientName       = "",
    [string]$SiteUrl          = "",
    [string]$JettyPort        = "3000",
    [string]$DbHost           = "localhost",
    [string]$DbPort           = "5432",
    [string]$DbName           = "metabase_internal",
    [string]$DbUser           = "metabase_app",
    [string]$JavaOpts         = "-Xmx768m -Xms256m",
    [string]$SqlHost          = "sql.internal.roble",
    [int]   $SqlPort          = 1433,
    [string]$ScriptsPath      = "C:\metabase\scripts",
    [string]$ExpectedVersion  = "0.59.6.3",
    [switch]$SkipPrereqs,
    [switch]$DryRun
)

$BaseUrl = "http://localhost:$JettyPort"

Write-Host "======================================="
Write-Host " INSTALACION METABASE - ORQUESTADOR"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se ejecutara ninguna fase."
    Write-Host ""
    Write-Host "--- PLAN DE EJECUCION ---"
    Write-Host "  FASE 0  validate_vm_prerequisites.ps1 -SqlHost $SqlHost -SqlPort $SqlPort"
    Write-Host "  FASE 1-5 install_metabase_service.ps1  (solicitara password de BD)"
    Write-Host "  FASE 6  Start-Service Metabase"
    Write-Host "  FASE 6  Poll $BaseUrl/api/health  (hasta 2 minutos)"
    Write-Host ""
    Write-Host "  Parametros que se usarian:"
    Write-Host "  ClientName : $(if ($ClientName) { $ClientName } else { '<se solicitara>' })"
    Write-Host "  SiteUrl    : $(if ($SiteUrl) { $SiteUrl } else { '<se solicitara>' })"
    Write-Host "  JettyPort  : $JettyPort"
    Write-Host "  DbHost     : $DbHost"
    Write-Host "  DbPort     : $DbPort"
    Write-Host "  DbName     : $DbName"
    Write-Host "  DbUser     : $DbUser"
    Write-Host "  JavaOpts   : $JavaOpts"
    Write-Host "  SqlHost    : $SqlHost"
    Write-Host "  SqlPort    : $SqlPort"
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: DRYRUN completado"
    Write-Host "======================================="
    exit 0
}

# Recolectar parametros requeridos antes de empezar
if ([string]::IsNullOrWhiteSpace($ClientName)) {
    $ClientName = Read-Host "  Nombre del cliente"
    if ([string]::IsNullOrWhiteSpace($ClientName)) {
        Write-Host "ERROR: -ClientName es requerido."
        exit 1
    }
}

if ([string]::IsNullOrWhiteSpace($SiteUrl)) {
    $SiteUrl = Read-Host "  MB_SITE_URL (ej: http://vm.internal.roble:3000)"
    if ([string]::IsNullOrWhiteSpace($SiteUrl)) {
        Write-Host "ERROR: -SiteUrl es requerido."
        exit 1
    }
}

if ([string]::IsNullOrWhiteSpace($SqlHost)) {
    $SqlHost = Read-Host "  Host SQL Server [$SqlHost]"
}

Write-Host ""
Write-Host "  Cliente   : $ClientName"
Write-Host "  Site URL  : $SiteUrl"
Write-Host "  SQL Server: $SqlHost`:$SqlPort"
Write-Host ""
Write-Host "AVISO: se solicitara la password de PostgreSQL durante FASE 1-5."
Write-Host ""

# -----------------------------------------------
Write-Host "======================================="
Write-Host " FASE 0 - PREREQUISITOS"
Write-Host "======================================="

$prereqScript = "$ScriptsPath\validate_vm_prerequisites.ps1"
if (-not (Test-Path $prereqScript)) {
    Write-Host "FAIL: No se encuentra $prereqScript"
    Write-Host "  Ejecutar update_vm_scripts.ps1 para sincronizar los scripts."
    exit 1
}

if ($SkipPrereqs) {
    Write-Host "  INFO: Verificacion de prerequisitos omitida (-SkipPrereqs)."
} else {
    & powershell.exe -ExecutionPolicy Bypass -File $prereqScript -SqlHost $SqlHost -SqlPort $SqlPort
    if ($LASTEXITCODE -ne 0) {
        Write-Host ""
        Write-Host "FAIL: Prerequisitos no cumplidos. Corregir antes de continuar."
        exit 1
    }
}

Write-Host ""
Write-Host "FASE 0: PASS"

# -----------------------------------------------
Write-Host ""
Write-Host "======================================="
Write-Host " FASE 1-5 - INSTALACION DEL SERVICIO"
Write-Host "======================================="

$installScript = "$ScriptsPath\install_metabase_service.ps1"
if (-not (Test-Path $installScript)) {
    Write-Host "FAIL: No se encuentra $installScript"
    exit 1
}

& powershell.exe -ExecutionPolicy Bypass -File $installScript `
    -ClientName $ClientName `
    -SiteUrl    $SiteUrl `
    -JettyPort  $JettyPort `
    -DbHost     $DbHost `
    -DbPort     $DbPort `
    -DbName     $DbName `
    -DbUser     $DbUser `
    -JavaOpts   $JavaOpts

if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "FAIL: Instalacion del servicio fallida. Ver output arriba."
    exit 1
}

Write-Host ""
Write-Host "FASE 1-5: PASS"

# -----------------------------------------------
Write-Host ""
Write-Host "======================================="
Write-Host " FASE 6 - ARRANQUE Y VALIDACION"
Write-Host "======================================="

Write-Host "Iniciando servicio Metabase..."
try {
    Start-Service -Name "Metabase" -ErrorAction Stop
    Write-Host "PASS: Servicio iniciado."
} catch {
    Write-Host "FAIL: No se pudo iniciar el servicio."
    Write-Host "  $($_.Exception.Message)"
    exit 1
}

Write-Host ""
Write-Host "Esperando que Metabase responda en $BaseUrl/api/health"
Write-Host "  (puede tardar hasta 2 minutos)..."
Write-Host ""

$maxAttempts = 24
$waitSec     = 5
$healthy     = $false

for ($i = 1; $i -le $maxAttempts; $i++) {
    Start-Sleep -Seconds $waitSec
    try {
        $resp = Invoke-RestMethod -Uri "$BaseUrl/api/health" -Method GET -TimeoutSec 5
        if ($resp.status -eq "ok") {
            $healthy = $true
            Write-Host "  PASS: /api/health respondio en intento $i ($($i * $waitSec) seg)"
            break
        }
    } catch {
        Write-Host "  Intento $i/$maxAttempts - sin respuesta aun..."
    }
}

if (-not $healthy) {
    Write-Host ""
    Write-Host "FAIL: Metabase no respondio en $($maxAttempts * $waitSec) segundos."
    Write-Host "  Revisar logs en C:\metabase\logs\"
    exit 1
}

Write-Host ""
Write-Host "FASE 6: PASS"

# --- Verificacion de version ---
if ($ExpectedVersion) {
    Write-Host ""
    Write-Host "  Verificando version instalada..."
    try {
        $props = Invoke-RestMethod -Uri "$BaseUrl/api/session/properties" -Method GET -TimeoutSec 10
        $runningVersion = $props.version.tag
        if ($runningVersion.TrimStart('v') -eq $ExpectedVersion.TrimStart('v')) {
            Write-Host "  PASS: Version $runningVersion coincide con la esperada."
        } else {
            Write-Host "FAIL: Version instalada ($runningVersion) no coincide con la esperada ($ExpectedVersion)."
            Write-Host "  Verificar que metabase.jar sea el correcto (copiar desde server-erp-prue)."
            exit 1
        }
    } catch {
        Write-Host "  WARN: No se pudo verificar la version. Metabase activo pero version no confirmada."
    }
}

# -----------------------------------------------
Write-Host ""
Write-Host "======================================="
Write-Host " RESULTADO FINAL: PASS"
Write-Host "======================================="
Write-Host ""
Write-Host "Metabase instalado y activo en $SiteUrl"
Write-Host ""
Write-Host "Proximos pasos manuales:"
Write-Host "  Fase 8 : Completar wizard en navegador ($SiteUrl)"
Write-Host "  Fase 10: Conectar SQL Server via wizard o connect_metabase_sqlserver.ps1"
Write-Host "  Fase 12: Ejecutar smoke tests:"
Write-Host "    powershell -ExecutionPolicy Bypass -File $ScriptsPath\run_smoke_tests.ps1"
