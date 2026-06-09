param(
    [string]$ConfigFile  = "C:\metabase\config\client-config.json",
    [string]$ScriptsPath = "C:\metabase\scripts",
    [switch]$SkipJava,
    [switch]$SkipPostgres,
    [switch]$DryRun
)

# --- Leer config ---
if (-not (Test-Path $ConfigFile)) {
    Write-Host "FAIL: No se encuentra $ConfigFile"
    Write-Host "  Ejecutar: generate_client_config.ps1 -ConfigFile $ConfigFile"
    exit 1
}

try {
    $cfg = Get-Content $ConfigFile -Raw -Encoding UTF8 | ConvertFrom-Json
} catch {
    Write-Host "FAIL: No se pudo leer el config."
    Write-Host "  $($_.Exception.Message)"
    exit 1
}

$clienteCorto  = $cfg.cliente.nombre_corto
$clienteNombre = $cfg.cliente.nombre_completo
$vmHostname    = $cfg.vm.hostname
$sqlHost       = $cfg.sql_server.host
$sqlPuerto     = $cfg.sql_server.puerto
$sqlBase       = $cfg.sql_server.base_erp
$sqlUser       = $cfg.sql_server.usuario
$mbUrl         = $cfg.metabase.url
$mbPuerto      = $cfg.metabase.puerto
$mbEmail       = $cfg.metabase.admin_email
$mbFirstName   = $cfg.metabase.admin_firstname
$mbLastName    = $cfg.metabase.admin_lastname
$mbSiteName    = $cfg.metabase.site_name
$mbConnName    = $cfg.metabase.connection_name
$mbVersion     = $cfg.cliente.mb_version
$pgPuerto      = $cfg.postgres.puerto
$pgBase        = $cfg.postgres.base
$pgUser        = $cfg.postgres.usuario

Write-Host "======================================="
Write-Host " BOOTSTRAP METABASE"
Write-Host "======================================="
Write-Host "Fecha   : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo  : $env:COMPUTERNAME"
Write-Host "Config  : $ConfigFile"
Write-Host ""
Write-Host "  Cliente    : $clienteNombre ($clienteCorto)"
Write-Host "  VM         : $vmHostname"
Write-Host "  SQL Server : $sqlHost`:$sqlPuerto / $sqlBase"
Write-Host "  Metabase   : $mbUrl"
Write-Host "  PostgreSQL : localhost`:$pgPuerto / $pgBase"
Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se ejecuta ninguna fase."
    Write-Host ""
    Write-Host "--- PLAN DE EJECUCION ---"
    if (-not $SkipJava)     { Write-Host "  [FASE 1] install_java.ps1" }
    else                    { Write-Host "  [FASE 1] install_java.ps1         (OMITIDA -SkipJava)" }
    if (-not $SkipPostgres) { Write-Host "  [FASE 2] install_postgres.ps1     -PgPort $pgPuerto -MetabaseDb $pgBase -MetabaseUser $pgUser" }
    else                    { Write-Host "  [FASE 2] install_postgres.ps1     (OMITIDA -SkipPostgres)" }
    Write-Host "  [FASE 3] install_metabase.ps1      -ClientName $clienteCorto -SiteUrl $mbUrl -SqlHost $sqlHost -SqlPort $sqlPuerto -ExpectedVersion $mbVersion"
    Write-Host "  [FASE 4] setup_metabase_wizard.ps1 -BaseUrl $mbUrl -Email $mbEmail -SiteName '$mbSiteName'"
    Write-Host "  [FASE 5] connect_metabase_sqlserver.ps1 -BaseUrl $mbUrl -MbUser $mbEmail -DbHost $sqlHost -DbPort $sqlPuerto -DbName $sqlBase -DbUser $sqlUser -ConnName '$mbConnName'"
    Write-Host "  [FASE 6] run_smoke_tests.ps1       -BaseUrl $mbUrl -DatabaseId 2"
    Write-Host ""
    Write-Host "  Passwords que se pediran interactivamente:"
    Write-Host "  - postgres superusuario          (Fase 2)"
    Write-Host "  - $pgUser (BD interna)           (Fases 2 y 3)"
    Write-Host "  - Admin Metabase                 (Fases 4 y 5)"
    Write-Host "  - $sqlUser SQL Server            (Fase 5)"
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: DRYRUN completado"
    Write-Host "======================================="
    exit 0
}

# --- Helper ---
function Invoke-Phase {
    param([string]$Label, [string]$Script, [string[]]$ScriptArgs)
    Write-Host ""
    Write-Host "======================================="
    Write-Host " $Label"
    Write-Host "======================================="
    if (-not (Test-Path $Script)) {
        Write-Host "FAIL: No se encuentra $Script"
        Write-Host "  Ejecutar update_vm_scripts.ps1 para sincronizar scripts."
        exit 1
    }
    & powershell.exe -ExecutionPolicy Bypass -File $Script @ScriptArgs
    if ($LASTEXITCODE -ne 0) {
        Write-Host ""
        Write-Host "FAIL: $Label fallo (exit $LASTEXITCODE). Bootstrap abortado."
        exit 1
    }
}

# --- FASE 1 - Java ---
if (-not $SkipJava) {
    Invoke-Phase "FASE 1 - JAVA 21" "$ScriptsPath\install_java.ps1" @()
} else {
    Write-Host "[FASE 1] Java: omitida (-SkipJava)"
}

# --- FASE 2 - PostgreSQL ---
if (-not $SkipPostgres) {
    Invoke-Phase "FASE 2 - POSTGRESQL 18" "$ScriptsPath\install_postgres.ps1" @(
        "-PgPort",       "$pgPuerto",
        "-MetabaseDb",   "$pgBase",
        "-MetabaseUser", "$pgUser"
    )
} else {
    Write-Host "[FASE 2] PostgreSQL: omitida (-SkipPostgres)"
}

# --- FASE 3 - Servicio Metabase ---
Invoke-Phase "FASE 3 - SERVICIO METABASE" "$ScriptsPath\install_metabase.ps1" @(
    "-ClientName",      "$clienteCorto",
    "-SiteUrl",         "$mbUrl",
    "-JettyPort",       "$mbPuerto",
    "-SqlHost",         "$sqlHost",
    "-SqlPort",         "$sqlPuerto",
    "-DbPort",          "$pgPuerto",
    "-DbName",          "$pgBase",
    "-DbUser",          "$pgUser",
    "-ScriptsPath",     "$ScriptsPath",
    "-ExpectedVersion", "$mbVersion"
)

# --- FASE 4 - Wizard ---
Invoke-Phase "FASE 4 - WIZARD INICIAL" "$ScriptsPath\setup_metabase_wizard.ps1" @(
    "-BaseUrl",    "$mbUrl",
    "-FirstName",  "$mbFirstName",
    "-LastName",   "$mbLastName",
    "-Email",      "$mbEmail",
    "-SiteName",   "$mbSiteName"
)

# --- FASE 5 - SQL Server ---
Invoke-Phase "FASE 5 - CONEXION SQL SERVER" "$ScriptsPath\connect_metabase_sqlserver.ps1" @(
    "-BaseUrl",  "$mbUrl",
    "-MbUser",   "$mbEmail",
    "-DbHost",   "$sqlHost",
    "-DbPort",   "$sqlPuerto",
    "-DbName",   "$sqlBase",
    "-DbUser",   "$sqlUser",
    "-ConnName", "$mbConnName"
)

# --- FASE 6 - Smoke tests ---
Invoke-Phase "FASE 6 - SMOKE TESTS" "$ScriptsPath\run_smoke_tests.ps1" @(
    "-BaseUrl",    "$mbUrl",
    "-DatabaseId", "2"
)

Write-Host ""
Write-Host "======================================="
Write-Host " BOOTSTRAP COMPLETADO - PASS"
Write-Host "======================================="
Write-Host ""
Write-Host "  Cliente  : $clienteNombre"
Write-Host "  Metabase : $mbUrl"
Write-Host "  Admin    : $mbEmail"
Write-Host ""
Write-Host "Pendiente (manual):"
Write-Host "  META-013: apply_template_local.ps1 (template semantico)"
