param(
    [string]$EnvFile = "C:\metabase\config\metabase-env.ps1"
)

Write-Host "======================================="
Write-Host " VALIDACION VARIABLES DB METABASE"
Write-Host "======================================="
Write-Host "EnvFile: $EnvFile"
Write-Host ""

# Verificar que el archivo de configuracion existe
if (-not (Test-Path $EnvFile)) {
    Write-Host "FAIL: No se encontro el archivo de configuracion: $EnvFile"
    Write-Host "RESULTADO FINAL: FAIL"
    exit 1
}

Write-Host "PASS: Archivo de configuracion encontrado."
Write-Host ""

# Cargar las variables del archivo via dot-source
try {
    . $EnvFile
} catch {
    Write-Host "FAIL: Error al cargar $EnvFile"
    Write-Host $_.Exception.Message
    Write-Host "RESULTADO FINAL: FAIL"
    exit 1
}

Write-Host "Verificando variables requeridas..."
Write-Host ""

$required = @(
    "MB_DB_TYPE",
    "MB_DB_HOST",
    "MB_DB_PORT",
    "MB_DB_DBNAME",
    "MB_DB_USER",
    "MB_DB_PASS"
)

$missing = @()

foreach ($var in $required) {
    $value = [Environment]::GetEnvironmentVariable($var)
    if ([string]::IsNullOrWhiteSpace($value)) {
        Write-Host "FAIL: Falta $var"
        $missing += $var
    } else {
        Write-Host "PASS: $var=<REDACTED>"
    }
}

Write-Host ""

if ($missing.Count -gt 0) {
    Write-Host "Variables faltantes: $($missing -join ', ')"
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: FAIL"
    Write-Host "======================================="
    exit 1
}

Write-Host "======================================="
Write-Host " RESULTADO FINAL: PASS"
Write-Host "======================================="
exit 0
