param(
    [string]$OutputPath = "C:\metabase\config\metabase-env.ps1",
    [switch]$DryRun
)

Write-Host "======================================="
Write-Host " GENERADOR DE CONFIGURACION METABASE"
Write-Host "======================================="
Write-Host ""
Write-Host "AVISO: El archivo generado contiene credenciales."
Write-Host "       NO subir al repositorio git."
Write-Host "       Gestionar fuera del control de versiones."
Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se escribira ningun archivo."
    Write-Host ""
}

# Recoleccion interactiva de parametros
$ClientName = Read-Host "  Nombre del cliente"
if ([string]::IsNullOrWhiteSpace($ClientName)) {
    Write-Host "ERROR: El nombre del cliente no puede estar vacio."
    exit 1
}

$SiteUrl = Read-Host "  MB_SITE_URL (ej: http://vm.internal.roble:3000)"
if ([string]::IsNullOrWhiteSpace($SiteUrl)) {
    Write-Host "ERROR: MB_SITE_URL no puede estar vacio."
    exit 1
}

$JettyPortInput = Read-Host "  Puerto Metabase [3000]"
$JettyPort = if ([string]::IsNullOrWhiteSpace($JettyPortInput)) { "3000" } else { $JettyPortInput }

$DbHostInput = Read-Host "  Host DB [localhost]"
$DbHost = if ([string]::IsNullOrWhiteSpace($DbHostInput)) { "localhost" } else { $DbHostInput }

$DbPortInput = Read-Host "  Puerto DB [5432]"
$DbPort = if ([string]::IsNullOrWhiteSpace($DbPortInput)) { "5432" } else { $DbPortInput }

$DbNameInput = Read-Host "  Nombre DB [metabase_internal]"
$DbName = if ([string]::IsNullOrWhiteSpace($DbNameInput)) { "metabase_internal" } else { $DbNameInput }

$DbUserInput = Read-Host "  Usuario DB [metabase_app]"
$DbUser = if ([string]::IsNullOrWhiteSpace($DbUserInput)) { "metabase_app" } else { $DbUserInput }

$DbPassSecure = Read-Host "  Password DB" -AsSecureString
if ($DbPassSecure.Length -eq 0) {
    Write-Host "ERROR: La password no puede estar vacia."
    exit 1
}
$DbPass = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($DbPassSecure))

$Fecha = Get-Date -Format "yyyy-MM-dd"

# Contenido del archivo
$Content = @"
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

# === Java (ajustar segun RAM de la VM) ===
`$env:JAVA_OPTS = "-Xmx768m -Xms256m"

# === Logs ===
`$env:MB_LOG_DIR = "C:\metabase\logs"
"@

# Modo DryRun: mostrar con password redactada
if ($DryRun) {
    $Preview = $Content -replace [regex]::Escape("`$env:MB_DB_PASS   = `"$DbPass`""), "`$env:MB_DB_PASS   = `"<REDACTED>`""
    Write-Host ""
    Write-Host "--- CONTENIDO QUE SE GENERARIA ---"
    Write-Host ""
    Write-Host $Preview
    Write-Host ""
    Write-Host "--- FIN DRYRUN ---"
    Write-Host "Ruta destino: $OutputPath"
    Write-Host "No se escribio ningun archivo."
    exit 0
}

# Verificar ruta de salida
$Dir = Split-Path $OutputPath -Parent
if (-not (Test-Path $Dir)) {
    New-Item -ItemType Directory -Path $Dir -Force | Out-Null
    Write-Host "INFO: Carpeta creada: $Dir"
}

if (Test-Path $OutputPath) {
    Write-Host ""
    Write-Host "AVISO: El archivo ya existe: $OutputPath"
    $Confirm = Read-Host "  Sobreescribir? [s/N]"
    if ($Confirm -ne "s" -and $Confirm -ne "S") {
        Write-Host "Operacion cancelada. No se modifico ningun archivo."
        exit 0
    }
}

$Content | Set-Content -Path $OutputPath -Encoding UTF8

Write-Host ""
Write-Host "PASS: Archivo generado en $OutputPath"
Write-Host ""
Write-Host "AVISO: Este archivo contiene credenciales. NO subir al repositorio."
Write-Host ""
Write-Host "Proximo paso — validar configuracion:"
Write-Host "  powershell -ExecutionPolicy Bypass -File validate_metabase_db_env.ps1 -EnvFile ""$OutputPath"""
