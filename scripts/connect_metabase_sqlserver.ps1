param(
    [string]$BaseUrl  = "http://localhost:3000",
    [string]$MbUser   = "",
    [string]$DbHost   = "sql.internal.roble",
    [int]   $DbPort   = 1433,
    [string]$DbName   = "",
    [string]$DbUser   = "INFORMES",
    [string]$ConnName = "",
    [switch]$DryRun
)

Write-Host "======================================="
Write-Host " CONECTAR SQL SERVER EN METABASE"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se creara ninguna conexion en Metabase."
    Write-Host ""
}

# Recoleccion de parametros (solo pide los que no fueron provistos)
if (-not $PSBoundParameters.ContainsKey('BaseUrl')) {
    $in = Read-Host "  URL de Metabase [$BaseUrl]"
    if (-not [string]::IsNullOrWhiteSpace($in)) { $BaseUrl = $in }
}

if (-not $PSBoundParameters.ContainsKey('DbHost')) {
    $in = Read-Host "  Host SQL Server [$DbHost]"
    if (-not [string]::IsNullOrWhiteSpace($in)) { $DbHost = $in }
}
if ([string]::IsNullOrWhiteSpace($DbHost)) {
    Write-Host "ERROR: El host SQL Server no puede estar vacio."
    exit 1
}

if (-not $PSBoundParameters.ContainsKey('DbPort')) {
    $in = Read-Host "  Puerto SQL Server [$DbPort]"
    if (-not [string]::IsNullOrWhiteSpace($in)) { $DbPort = [int]$in }
}

if ([string]::IsNullOrWhiteSpace($DbName)) {
    $DbName = Read-Host "  Nombre de la base SQL Server"
    if ([string]::IsNullOrWhiteSpace($DbName)) {
        Write-Host "ERROR: El nombre de la base no puede estar vacio."
        exit 1
    }
}

if (-not $PSBoundParameters.ContainsKey('DbUser')) {
    $in = Read-Host "  Usuario SQL Server [$DbUser]"
    if (-not [string]::IsNullOrWhiteSpace($in)) { $DbUser = $in }
}

if ([string]::IsNullOrWhiteSpace($ConnName)) {
    $defaultConn = "$DbName - Reportes"
    $in = Read-Host "  Nombre visible en Metabase [$defaultConn]"
    $ConnName = if ([string]::IsNullOrWhiteSpace($in)) { $defaultConn } else { $in }
}

Write-Host ""
Write-Host "--- PARAMETROS ---"
Write-Host "  Metabase URL  : $BaseUrl"
Write-Host "  SQL Server    : $DbHost`:$DbPort"
Write-Host "  Base          : $DbName"
Write-Host "  Usuario SQL   : $DbUser"
Write-Host "  Nombre conexion: $ConnName"
Write-Host ""

if ($DryRun) {
    Write-Host ""
    Write-Host "DRYRUN: Se crearia conexion '$ConnName' en $BaseUrl"
    Write-Host "  Motor : sqlserver"
    Write-Host "  Host  : $DbHost`:$DbPort"
    Write-Host "  Base  : $DbName"
    Write-Host "  Usuario: $DbUser"
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: DRYRUN completado"
    Write-Host "======================================="
    exit 0
}

# Credenciales Metabase
Write-Host "---------------------------------------"
Write-Host " Credenciales admin Metabase"
Write-Host "---------------------------------------"
Write-Host ""

if ([string]::IsNullOrWhiteSpace($MbUser)) { $MbUser = Read-Host "  >> Usuario Metabase (email)" }
$mbUser    = $MbUser
$mbPassSec = Read-Host "  >> Contrasena Metabase" -AsSecureString
$mbPass    = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
                 [Runtime.InteropServices.Marshal]::SecureStringToBSTR($mbPassSec))

Write-Host ""
Write-Host "Autenticando en Metabase..."

try {
    $loginBody = ConvertTo-Json @{ username = $mbUser; password = $mbPass }
    $session   = Invoke-RestMethod -Uri "$BaseUrl/api/session" -Method POST -Body $loginBody -ContentType "application/json"
    $token     = $session.id
    Write-Host "PASS: Login exitoso."
} catch {
    Write-Host "FAIL: No se pudo autenticar en Metabase."
    Write-Host "  $($_.Exception.Message)"
    exit 1
}

# Credenciales SQL Server
Write-Host ""
Write-Host "---------------------------------------"
Write-Host " Credenciales SQL Server"
Write-Host "---------------------------------------"
Write-Host ""

$dbPassSec = Read-Host "  >> Contrasena SQL Server (usuario $DbUser)" -AsSecureString
$dbPass    = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
                 [Runtime.InteropServices.Marshal]::SecureStringToBSTR($dbPassSec))

# Crear conexion
Write-Host ""
Write-Host "Creando conexion en Metabase..."

$headers = @{ "X-Metabase-Session" = $token }

try {
    $body = ConvertTo-Json @{
        name    = $ConnName
        engine  = "sqlserver"
        details = @{
            host     = $DbHost
            port     = $DbPort
            db       = $DbName
            user     = $DbUser
            password = $dbPass
        }
    } -Depth 5

    $db = Invoke-RestMethod -Uri "$BaseUrl/api/database" -Method POST -Headers $headers -Body $body -ContentType "application/json"
    $dbId = $db.id
    Write-Host "PASS: Conexion creada."
    Write-Host "  ID    : $dbId"
    Write-Host "  Nombre: $($db.name)"
    Write-Host "  Motor : $($db.engine)"
} catch {
    Write-Host "FAIL: No se pudo crear la conexion."
    Write-Host "  $($_.Exception.Message)"
    exit 1
}

# Validar con consulta simple
Write-Host ""
Write-Host "Ejecutando consulta de validacion..."

try {
    $queryBody = ConvertTo-Json @{
        database = $dbId
        type     = "native"
        native   = @{
            query = "SELECT TOP 5 TABLE_NAME, TABLE_TYPE FROM INFORMATION_SCHEMA.TABLES ORDER BY TABLE_NAME"
        }
    } -Depth 5

    $result = Invoke-RestMethod -Uri "$BaseUrl/api/dataset" -Method POST -Headers $headers -Body $queryBody -ContentType "application/json"
    $rowCount = $result.data.rows.Count
    Write-Host "PASS: Consulta ejecutada correctamente."
    Write-Host "  Filas devueltas: $rowCount"
    if ($rowCount -gt 0) {
        Write-Host "  Primeras tablas:"
        foreach ($row in $result.data.rows) {
            Write-Host "    $($row[0]) | $($row[1])"
        }
    }
} catch {
    Write-Host "OBSERVED: No se pudo ejecutar la consulta de validacion."
    Write-Host "  $($_.Exception.Message)"
    Write-Host "  La conexion fue creada - validar manualmente en Metabase."
}

Write-Host ""
Write-Host "======================================="
Write-Host " RESULTADO FINAL: PASS"
Write-Host "======================================="
Write-Host ""
Write-Host "Conexion disponible en: $BaseUrl"
Write-Host "ID de la base en Metabase: $dbId"
Write-Host "Credenciales no registradas en este output."
