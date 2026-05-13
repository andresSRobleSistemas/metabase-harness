param(
    [string]$BaseUrl    = "http://localhost:3000",
    [string]$DbHost     = "sql.internal.roble",
    [int]   $DbPort     = 1443,
    [string]$DbName     = "Roble0000",
    [string]$DbUser     = "INFORMES",
    [string]$ConnName   = "Roble0000 - Reportes"
)

Write-Host "======================================="
Write-Host " CONECTAR SQL SERVER EN METABASE"
Write-Host "======================================="
Write-Host "BaseUrl : $BaseUrl"
Write-Host "Servidor: $DbHost`:$DbPort"
Write-Host "Base    : $DbName"
Write-Host "Usuario : $DbUser"
Write-Host ""
Write-Host "---------------------------------------"
Write-Host " Credenciales admin Metabase"
Write-Host "---------------------------------------"
Write-Host ""

$mbUser     = Read-Host "  >> Usuario Metabase (email)"
$mbPassSec  = Read-Host "  >> Contrasena Metabase     " -AsSecureString
$mbPass     = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
                  [Runtime.InteropServices.Marshal]::SecureStringToBSTR($mbPassSec))

Write-Host ""
Write-Host "Autenticando en Metabase..."

try {
    $loginBody = ConvertTo-Json @{ username = $mbUser; password = $mbPass }
    $session   = Invoke-RestMethod -Uri "$BaseUrl/api/session" -Method POST -Body $loginBody -ContentType "application/json"
    $token     = $session.id
    Write-Host "PASS: Login Metabase exitoso."
} catch {
    Write-Host "FAIL: No se pudo autenticar en Metabase."
    Write-Host $_.Exception.Message
    exit 1
}

Write-Host ""
Write-Host "---------------------------------------"
Write-Host " Credenciales SQL Server"
Write-Host "---------------------------------------"
Write-Host ""

$dbPassSec = Read-Host "  >> Contrasena SQL Server (usuario $DbUser)" -AsSecureString
$dbPass    = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
                 [Runtime.InteropServices.Marshal]::SecureStringToBSTR($dbPassSec))

Write-Host ""
Write-Host "Conectando base de datos en Metabase..."

try {
    $headers = @{ "X-Metabase-Session" = $token }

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
    Write-Host "PASS: Base de datos creada en Metabase."
    Write-Host "  ID    : $($db.id)"
    Write-Host "  Nombre: $($db.name)"
    Write-Host "  Motor : $($db.engine)"
} catch {
    Write-Host "FAIL: No se pudo conectar la base de datos."
    Write-Host $_.Exception.Message
    exit 1
}

Write-Host ""
Write-Host "======================================="
Write-Host " RESULTADO FINAL: PASS"
Write-Host "======================================="
exit 0
