param(
    [string]$BaseUrl = "http://localhost:3000"
)

Write-Host "======================================="
Write-Host " VALIDACION LOGIN METABASE"
Write-Host "======================================="
Write-Host "BaseUrl: $BaseUrl"
Write-Host ""
Write-Host "---------------------------------------"
Write-Host " Ingresa las credenciales del admin"
Write-Host " (usuario y contrasena de Metabase)"
Write-Host "---------------------------------------"
Write-Host ""

$user       = Read-Host "  >> Usuario (email)"
$passSecure = Read-Host "  >> Contrasena     " -AsSecureString
$pass     = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
                [Runtime.InteropServices.Marshal]::SecureStringToBSTR($passSecure))

$body = "{`"username`":`"$user`",`"password`":`"$pass`"}"

Write-Host ""
Write-Host "Probando login..."

try {
    $r = Invoke-WebRequest -Uri "$BaseUrl/api/session" -Method POST -Body $body -ContentType "application/json" -UseBasicParsing -TimeoutSec 10
    Write-Host "PASS: Login exitoso."
    Write-Host "StatusCode: $($r.StatusCode)"
} catch {
    $code = $_.Exception.Response.StatusCode.value__
    Write-Host "FAIL: Login fallido. HTTP $code"
    Write-Host $_.Exception.Message
    exit 1
}

Write-Host ""
Write-Host "======================================="
Write-Host " RESULTADO FINAL: PASS"
Write-Host "======================================="
exit 0
