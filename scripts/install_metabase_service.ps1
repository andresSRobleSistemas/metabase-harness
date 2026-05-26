param(
    [string]$ClientName = "",
    [string]$SiteUrl    = "",
    [string]$JettyPort  = "3000",
    [string]$DbHost     = "localhost",
    [string]$DbPort     = "5432",
    [string]$DbName     = "metabase_internal",
    [string]$DbUser     = "metabase_app",
    [string]$JavaOpts   = "-Xmx768m -Xms256m",
    [switch]$DryRun
)

$NssmPath   = "C:\metabase\nssm\nssm.exe"
$ConfigFile = "C:\metabase\config\metabase-env.ps1"
$StartFile  = "C:\metabase\start-metabase.ps1"
$Folders    = @(
    "C:\metabase\app",
    "C:\metabase\backup",
    "C:\metabase\config",
    "C:\metabase\logs",
    "C:\metabase\nssm"
)

Write-Host "======================================="
Write-Host " INSTALACION METABASE - SERVICIO"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se escribira ni instalara nada."
    Write-Host ""
}

# Parametros requeridos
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

$DbPassSecure = Read-Host "  Password DB ($DbUser)" -AsSecureString
if ($DbPassSecure.Length -eq 0) {
    Write-Host "ERROR: La password no puede estar vacia."
    exit 1
}
$DbPass = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($DbPassSecure))

$Fecha = Get-Date -Format "yyyy-MM-dd"

# Verificar que el servicio no exista
$existingService = Get-Service -Name "Metabase" -ErrorAction SilentlyContinue
if ($existingService) {
    if ($DryRun) {
        Write-Host "OBSERVED: El servicio 'Metabase' ya existe - en DryRun se omite la instalacion NSSM."
    } else {
        Write-Host "ERROR: El servicio 'Metabase' ya existe. Eliminarlo antes de continuar:"
        Write-Host "  C:\metabase\nssm\nssm.exe remove Metabase confirm"
        exit 1
    }
}

Write-Host ""
Write-Host "--- PARAMETROS ---"
Write-Host "  Cliente    : $ClientName"
Write-Host "  Site URL   : $SiteUrl"
Write-Host "  Jetty Port : $JettyPort"
Write-Host "  DB Host    : $DbHost"
Write-Host "  DB Port    : $DbPort"
Write-Host "  DB Name    : $DbName"
Write-Host "  DB User    : $DbUser"
Write-Host "  Java Opts  : $JavaOpts"
Write-Host "  DB Pass    : <REDACTED>"
Write-Host ""

# [1] Carpetas
Write-Host "[1] Estructura de carpetas..."
foreach ($folder in $Folders) {
    if (Test-Path $folder) {
        Write-Host "  INFO: Ya existe - $folder"
    } else {
        if ($DryRun) {
            Write-Host "  DRYRUN: Crearia - $folder"
        } else {
            New-Item -ItemType Directory -Force -Path $folder | Out-Null
            Write-Host "  PASS: Creada - $folder"
        }
    }
}

# [2] metabase-env.ps1
Write-Host ""
Write-Host "[2] Generando metabase-env.ps1..."

$envContent = @"
# Configuracion de Metabase - $ClientName
# Generado   : $Fecha
# Version    : <VERSION_METABASE>
# Responsable: <TECNICO>

# === Base interna (PostgreSQL) ===
`$env:MB_DB_TYPE   = "postgres"
`$env:MB_DB_HOST   = "$DbHost"
`$env:MB_DB_PORT   = "$DbPort"
`$env:MB_DB_DBNAME = "$DbName"
`$env:MB_DB_USER   = "$DbUser"
`$env:MB_DB_PASS   = "$DbPass"

# === Servidor web ===
`$env:MB_JETTY_HOST = "0.0.0.0"
`$env:MB_JETTY_PORT = "$JettyPort"
`$env:MB_SITE_URL   = "$SiteUrl"
`$env:MB_SITE_NAME  = "$ClientName - Reportes"

# === Seguridad ===
`$env:MB_PASSWORD_COMPLEXITY = "strong"
`$env:MB_PASSWORD_LENGTH     = "10"

# === Java (ajustar segun RAM disponible en la VM) ===
`$env:JAVA_OPTS = "$JavaOpts"

# === Logs ===
`$env:MB_LOG_DIR = "C:\metabase\logs"
"@

if ($DryRun) {
    $preview = $envContent -replace [regex]::Escape("`$env:MB_DB_PASS   = `"$DbPass`""), "`$env:MB_DB_PASS   = `"<REDACTED>`""
    Write-Host ""
    Write-Host "--- CONTENIDO QUE SE GENERARIA ($ConfigFile) ---"
    Write-Host $preview
    Write-Host "--- FIN ---"
    Write-Host ""
} else {
    $envContent | Set-Content -Path $ConfigFile -Encoding UTF8
    Write-Host "  PASS: $ConfigFile generado."
}

# [3] start-metabase.ps1
Write-Host "[3] Generando start-metabase.ps1..."

$startContent = @'
. "C:\metabase\config\metabase-env.ps1"
Set-Location "C:\metabase\app"
& "$env:JAVA_HOME\bin\java.exe" ($env:JAVA_OPTS -split " ") -jar "C:\metabase\app\metabase.jar"
'@

if ($DryRun) {
    Write-Host "  DRYRUN: Crearia $StartFile"
} else {
    $startContent | Set-Content -Path $StartFile -Encoding UTF8
    Write-Host "  PASS: $StartFile generado."
}

# [4] Instalar servicio NSSM
Write-Host ""
Write-Host "[4] Instalando servicio con NSSM..."

if ($DryRun) {
    Write-Host "  DRYRUN: Instalaria servicio Metabase con NSSM"
    Write-Host "  DRYRUN: AppDirectory, AppStdout, AppStderr, AppExit, AppRotate configurados"
} else {
    if (-not (Test-Path $NssmPath)) {
        Write-Host "  FAIL: nssm.exe no encontrado en $NssmPath"
        Write-Host "  Copiar nssm.exe a $NssmPath antes de continuar."
        exit 1
    }

    & $NssmPath install Metabase powershell.exe "-ExecutionPolicy Bypass -NonInteractive -File C:\metabase\start-metabase.ps1" 2>&1 | Out-Null
    & $NssmPath set Metabase AppDirectory    "C:\metabase\app"                          2>&1 | Out-Null
    & $NssmPath set Metabase AppStdout       "C:\metabase\logs\metabase-stdout.log"     2>&1 | Out-Null
    & $NssmPath set Metabase AppStderr       "C:\metabase\logs\metabase-stderr.log"     2>&1 | Out-Null
    & $NssmPath set Metabase AppExit         Default Restart                            2>&1 | Out-Null
    & $NssmPath set Metabase AppRotateFiles  1                                          2>&1 | Out-Null
    & $NssmPath set Metabase AppRotateOnline 1                                          2>&1 | Out-Null
    & $NssmPath set Metabase AppRotateBytes  10485760                                   2>&1 | Out-Null

    $svc = Get-Service -Name Metabase -ErrorAction SilentlyContinue
    if ($svc) {
        Write-Host "  PASS: Servicio instalado - Status: $($svc.Status) - StartType: $($svc.StartType)"
    } else {
        Write-Host "  FAIL: Servicio no encontrado despues de la instalacion."
        exit 1
    }
}

Write-Host ""
Write-Host "======================================="
if ($DryRun) {
    Write-Host " RESULTADO FINAL: DRYRUN completado"
    Write-Host "======================================="
    Write-Host "Ningun archivo fue creado ni modificado."
} else {
    Write-Host " RESULTADO FINAL: PASS"
    Write-Host "======================================="
    Write-Host ""
    Write-Host "AVISO: $ConfigFile contiene credenciales. NO subir al repositorio."
    Write-Host ""
    Write-Host "Proximo paso - iniciar el servicio:"
    Write-Host "  Start-Service -Name Metabase"
    Write-Host ""
    Write-Host "Luego validar la API:"
    Write-Host "  powershell -ExecutionPolicy Bypass -File .\validate_metabase_api.ps1 -BaseUrl `"$SiteUrl`""
}
