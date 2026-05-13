param(
    [string]$BaseUrl = "http://localhost:3000"
)

Write-Host "======================================="
Write-Host " BASES DE DATOS CONECTADAS EN METABASE"
Write-Host "======================================="
Write-Host "BaseUrl: $BaseUrl"
Write-Host ""
Write-Host "---------------------------------------"
Write-Host " Ingresa las credenciales del admin"
Write-Host "---------------------------------------"
Write-Host ""

$user       = Read-Host "  >> Usuario (email)"
$passSecure = Read-Host "  >> Contrasena     " -AsSecureString
$pass       = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
                  [Runtime.InteropServices.Marshal]::SecureStringToBSTR($passSecure))

Write-Host ""
Write-Host "Autenticando..."

try {
    $loginBody = ConvertTo-Json @{ username = $user; password = $pass }
    $session   = Invoke-RestMethod -Uri "$BaseUrl/api/session" -Method POST -Body $loginBody -ContentType "application/json"
    $token     = $session.id
    Write-Host "PASS: Login exitoso."
} catch {
    Write-Host "FAIL: No se pudo autenticar. Verificar credenciales."
    Write-Host $_.Exception.Message
    exit 1
}

Write-Host ""
Write-Host "Consultando bases de datos conectadas..."

try {
    $headers = @{ "X-Metabase-Session" = $token }
    $result  = Invoke-RestMethod -Uri "$BaseUrl/api/database" -Headers $headers
    $dbs     = $result.data

    if ($dbs.Count -eq 0) {
        Write-Host "OBSERVED: No hay bases de datos conectadas ademas de la interna."
    } else {
        Write-Host "PASS: Bases de datos encontradas:"
        Write-Host ""
        $dbs | Format-Table id, name, engine -AutoSize
    }
} catch {
    Write-Host "FAIL: No se pudo consultar /api/database."
    Write-Host $_.Exception.Message
    exit 1
}

Write-Host "======================================="
Write-Host " RESULTADO FINAL: PASS"
Write-Host "======================================="
exit 0
