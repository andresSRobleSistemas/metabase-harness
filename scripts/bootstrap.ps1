param(
    [string]$ConfigFile  = "C:\metabase\config\client-config.json",
    [string]$ScriptsPath = "C:\metabase\scripts",
    [switch]$SkipJava,
    [switch]$SkipPostgres,
    [switch]$SkipMetabase,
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
$sqlSchema     = $cfg.sql_server.schema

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

$jarPath  = "C:\metabase\app\metabase.jar"
$nssmPath = "C:\metabase\nssm\nssm.exe"

# Crear carpetas siempre (seguro e idempotente, incluso en DryRun)
$carpetas = @("C:\metabase\app","C:\metabase\backup","C:\metabase\config","C:\metabase\logs","C:\metabase\nssm","C:\metabase\scripts")
foreach ($carpeta in $carpetas) {
    if (-not (Test-Path $carpeta)) {
        New-Item -ItemType Directory -Path $carpeta -Force | Out-Null
        Write-Host "  INFO: Carpeta creada - $carpeta"
    }
}

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se ejecuta ninguna fase."
    Write-Host ""
    Write-Host "--- PRE-VUELO ---"
    Write-Host "  Carpetas C:\metabase\* : listas"
    $dryFail = $false
    if (Test-Path $jarPath) {
        Write-Host "  PASS: $jarPath presente"
    } else {
        Write-Host "  FALTA: $jarPath - copiar desde server-erp-prue"
        $dryFail = $true
    }
    if (Test-Path $nssmPath) {
        Write-Host "  PASS: $nssmPath presente"
    } else {
        Write-Host "  FALTA: $nssmPath - copiar desde server-erp-prue"
        $dryFail = $true
    }
    Write-Host ""
    Write-Host "--- PLAN DE EJECUCION ---"
    Write-Host "  Fases 1-3 se auto-detectan: si ya estan instaladas se omiten."
    Write-Host ""
    if ($SkipJava)     { Write-Host "  [FASE 1] Java              (OMITIDA -SkipJava)" }
    else               { Write-Host "  [FASE 1] install_java.ps1  (se instala si Java 21 no esta en PATH)" }
    if ($SkipPostgres) { Write-Host "  [FASE 2] PostgreSQL        (OMITIDA -SkipPostgres)" }
    else               { Write-Host "  [FASE 2] install_postgres.ps1  (se instala si postgresql-x64-18 no esta Running)" }
    if ($SkipMetabase) { Write-Host "  [FASE 3] Metabase          (OMITIDA -SkipMetabase)" }
    else               { Write-Host "  [FASE 3] install_metabase.ps1  (se instala si servicio Metabase no esta activo)" }
    Write-Host "  [FASE 4] setup_metabase_wizard.ps1     -BaseUrl $mbUrl -Email $mbEmail -SiteName '$mbSiteName'"
    Write-Host "  [FASE 5] setup_sqlserver_user.ps1      -SqlHost $sqlHost -SqlPort $sqlPuerto -DbName $sqlBase -Schema $sqlSchema -UserName $sqlUser"
    Write-Host "  [FASE 6] connect_metabase_sqlserver.ps1 -BaseUrl $mbUrl -MbUser $mbEmail -DbHost $sqlHost -DbPort $sqlPuerto -DbName $sqlBase -DbUser $sqlUser -ConnName '$mbConnName'"
    Write-Host "  [FASE 7] run_smoke_tests.ps1            -BaseUrl $mbUrl -DatabaseId 2"
    Write-Host ""
    Write-Host "  Passwords que se pediran interactivamente:"
    Write-Host "  - postgres superusuario          (Fase 2, si no esta instalado)"
    Write-Host "  - $pgUser (BD interna)           (Fases 2 y 3, si no estan instalados)"
    Write-Host "  - Admin Metabase                 (Fases 4 y 6)"
    Write-Host "  - sa sysadmin SQL Server         (Fase 5)"
    Write-Host "  - $sqlUser SQL Server            (Fases 5 y 6)"
    Write-Host ""
    if ($dryFail) {
        Write-Host "======================================="
        Write-Host " RESULTADO FINAL: DRYRUN FAIL"
        Write-Host "======================================="
        Write-Host "  Copiar los binarios indicados y volver a ejecutar."
        exit 1
    }
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: DRYRUN OK - listo para bootstrap real"
    Write-Host "======================================="
    exit 0
}

# --- Pre-vuelo: validar binarios ---
Write-Host "======================================="
Write-Host " PRE-VUELO"
Write-Host "======================================="
Write-Host "  PASS: Estructura de carpetas C:\metabase\ lista."

$canonicalConfig = "C:\metabase\config\client-config.json"
if ($ConfigFile -ne $canonicalConfig -and -not (Test-Path $canonicalConfig)) {
    Copy-Item $ConfigFile $canonicalConfig -Force
    Write-Host "  INFO: Config copiada a $canonicalConfig"
}

$jarPath  = "C:\metabase\app\metabase.jar"
$nssmPath = "C:\metabase\nssm\nssm.exe"
$binFail  = $false

if (Test-Path $jarPath) {
    $jarSize = [math]::Round((Get-Item $jarPath).Length / 1MB)
    Write-Host "  PASS: metabase.jar presente ($jarSize MB)"
} else {
    Write-Host "FAIL: metabase.jar no encontrado en $jarPath"
    Write-Host "  Copiar desde server-erp-prue: C:\metabase\app\metabase.jar"
    $binFail = $true
}

if (Test-Path $nssmPath) {
    Write-Host "  PASS: nssm.exe presente"
} else {
    Write-Host "FAIL: nssm.exe no encontrado en $nssmPath"
    Write-Host "  Copiar desde server-erp-prue: C:\metabase\nssm\nssm.exe"
    $binFail = $true
}

if ($binFail) {
    Write-Host ""
    Write-Host "FAIL: Binarios faltantes. Copiar los archivos indicados y volver a ejecutar."
    exit 1
}

Write-Host ""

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
if ($SkipJava) {
    Write-Host "[FASE 1] Java: omitida (-SkipJava)"
} else {
    $javaOk = $false
    try { $javaOk = ((& java -version 2>&1 | Out-String) -match "21\.") } catch {}
    if ($javaOk) {
        Write-Host "[FASE 1] Java 21: ya instalado - SKIP"
    } else {
        Invoke-Phase "FASE 1 - JAVA 21" "$ScriptsPath\install_java.ps1" @()
    }
}

# --- FASE 2 - PostgreSQL ---
if ($SkipPostgres) {
    Write-Host "[FASE 2] PostgreSQL: omitida (-SkipPostgres)"
} else {
    $pgService = Get-Service "postgresql-x64-18" -ErrorAction SilentlyContinue
    if ($pgService -and $pgService.Status -eq "Running") {
        Write-Host "[FASE 2] PostgreSQL: ya instalado y activo - SKIP"
    } else {
        Invoke-Phase "FASE 2 - POSTGRESQL 18" "$ScriptsPath\install_postgres.ps1" @(
            "-PgPort",       "$pgPuerto",
            "-MetabaseDb",   "$pgBase",
            "-MetabaseUser", "$pgUser"
        )
    }
}

# --- FASE 3 - Metabase ---
if ($SkipMetabase) {
    Write-Host "[FASE 3] Metabase: omitida (-SkipMetabase)"
} else {
    $mbService = Get-Service "Metabase" -ErrorAction SilentlyContinue
    $mbActivo  = $false
    if ($mbService) {
        if ($mbService.Status -ne "Running") {
            Write-Host "[FASE 3] Metabase: servicio existe pero no esta activo - intentando iniciar..."
            try { Start-Service "Metabase" -ErrorAction Stop; Start-Sleep -Seconds 10 } catch {}
        }
        try {
            $h = Invoke-RestMethod -Uri "http://localhost:$mbPuerto/api/health" -Method GET -TimeoutSec 10
            $mbActivo = $h.status -eq "ok"
        } catch {}
    }
    if ($mbActivo) {
        Write-Host "[FASE 3] Metabase: ya instalado y activo - SKIP"
        try {
            $props      = Invoke-RestMethod -Uri "http://localhost:$mbPuerto/api/session/properties" -Method GET -TimeoutSec 10
            $vInstalled = $props.version.tag.TrimStart('v')
            $vExpected  = $mbVersion.TrimStart('v')
            if ($vInstalled -eq $vExpected) {
                Write-Host "  PASS: Version $($props.version.tag) verificada."
            } else {
                Write-Host "FAIL: Version instalada ($($props.version.tag)) no coincide con esperada ($mbVersion)."
                Write-Host "  Corregir metabase.jar (copiar desde server-erp-prue) antes de continuar."
                exit 1
            }
        } catch {
            Write-Host "  WARN: No se pudo verificar la version."
        }
    } else {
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
            "-ExpectedVersion", "$mbVersion",
            "-SkipPrereqs"
        )
    }
}

# --- FASE 4 - Wizard ---
Invoke-Phase "FASE 4 - WIZARD INICIAL" "$ScriptsPath\setup_metabase_wizard.ps1" @(
    "-BaseUrl",    "$mbUrl",
    "-FirstName",  "$mbFirstName",
    "-LastName",   "$mbLastName",
    "-Email",      "$mbEmail",
    "-SiteName",   "$mbSiteName"
)

# --- FASE 5 - Usuario SQL Server ---
Invoke-Phase "FASE 5 - USUARIO SQL SERVER" "$ScriptsPath\setup_sqlserver_user.ps1" @(
    "-SqlHost",  "$sqlHost",
    "-SqlPort",  "$sqlPuerto",
    "-DbName",   "$sqlBase",
    "-Schema",   "$sqlSchema",
    "-UserName", "$sqlUser"
)

# --- FASE 6 - Conexion SQL Server en Metabase ---
Invoke-Phase "FASE 6 - CONEXION SQL SERVER" "$ScriptsPath\connect_metabase_sqlserver.ps1" @(
    "-BaseUrl",  "$mbUrl",
    "-MbUser",   "$mbEmail",
    "-DbHost",   "$sqlHost",
    "-DbPort",   "$sqlPuerto",
    "-DbName",   "$sqlBase",
    "-DbUser",   "$sqlUser",
    "-ConnName", "$mbConnName"
)

# --- FASE 7 - Smoke tests ---
Invoke-Phase "FASE 7 - SMOKE TESTS" "$ScriptsPath\run_smoke_tests.ps1" @(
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
Write-Host ""
Write-Host "Abriendo Metabase en el navegador..."
Start-Process $mbUrl
