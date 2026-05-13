param(
    [string]$BaseUrl = "http://localhost:3000"
)

Write-Host "======================================="
Write-Host " VALIDACION API METABASE"
Write-Host "======================================="
Write-Host "BaseUrl: $BaseUrl"

$healthUrl = "$BaseUrl/api/health"

try {
    $response = Invoke-WebRequest -Uri $healthUrl -UseBasicParsing -TimeoutSec 10
    Write-Host "PASS: Metabase responde en /api/health"
    Write-Host "StatusCode: $($response.StatusCode)"
    Write-Host "Content:"
    Write-Host $response.Content
    exit 0
} catch {
    Write-Host "FAIL: No se pudo consultar $healthUrl"
    Write-Host $_.Exception.Message
    exit 1
}
