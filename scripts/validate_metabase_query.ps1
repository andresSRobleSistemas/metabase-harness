param(
    [string]$BaseUrl   = "http://localhost:3000",
    [int]   $DatabaseId = 2,
    [string]$Query     = "SELECT TOP 5 TABLE_NAME, TABLE_TYPE FROM INFORMATION_SCHEMA.TABLES ORDER BY TABLE_NAME"
)

Write-Host "======================================="
Write-Host " VALIDACION DE CONSULTA SQL EN METABASE"
Write-Host "======================================="
Write-Host "BaseUrl   : $BaseUrl"
Write-Host "DB ID     : $DatabaseId"
Write-Host "Query     : $Query"
Write-Host ""
Write-Host "---------------------------------------"
Write-Host " Credenciales admin Metabase"
Write-Host "---------------------------------------"
Write-Host ""

$mbUser    = Read-Host "  >> Usuario Metabase (email)"
$mbPassSec = Read-Host "  >> Contrasena Metabase     " -AsSecureString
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
    Write-Host "FAIL: No se pudo autenticar."
    Write-Host $_.Exception.Message
    exit 1
}

Write-Host ""
Write-Host "Ejecutando consulta SQL..."

try {
    $headers = @{ "X-Metabase-Session" = $token }

    $body = ConvertTo-Json @{
        database = $DatabaseId
        type     = "native"
        native   = @{ query = $Query }
    } -Depth 5

    $result = Invoke-RestMethod -Uri "$BaseUrl/api/dataset" -Method POST -Headers $headers -Body $body -ContentType "application/json"

    if ($result.error) {
        Write-Host "FAIL: La consulta retorno un error:"
        Write-Host "  $($result.error)"
        exit 1
    }

    $cols = $result.data.cols | ForEach-Object { $_.name }
    $rows = $result.data.rows

    Write-Host "PASS: Consulta ejecutada correctamente."
    Write-Host "  Columnas : $($cols -join ', ')"
    Write-Host "  Filas    : $($rows.Count)"
    Write-Host ""
    Write-Host "Primeras filas:"
    foreach ($row in $rows) {
        Write-Host "  $($row -join ' | ')"
    }
} catch {
    Write-Host "FAIL: No se pudo ejecutar la consulta."
    Write-Host $_.Exception.Message
    exit 1
}

Write-Host ""
Write-Host "======================================="
Write-Host " RESULTADO FINAL: PASS"
Write-Host "======================================="
exit 0
