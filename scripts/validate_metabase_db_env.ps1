Write-Host "======================================="
Write-Host " VALIDACION VARIABLES DB METABASE"
Write-Host "======================================="

$required = @(
    "MB_DB_TYPE",
    "MB_DB_DBNAME",
    "MB_DB_PORT",
    "MB_DB_USER",
    "MB_DB_HOST"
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

$password = [Environment]::GetEnvironmentVariable("MB_DB_PASS")
if ([string]::IsNullOrWhiteSpace($password)) {
    Write-Host "OBSERVED: MB_DB_PASS no está definida en el entorno actual."
} else {
    Write-Host "PASS: MB_DB_PASS=<REDACTED>"
}

if ($missing.Count -gt 0) {
    Write-Host "RESULTADO FINAL: FAIL"
    exit 1
}

Write-Host "RESULTADO FINAL: PASS"
exit 0
