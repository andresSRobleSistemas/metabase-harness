param(
    [string]$ServiceName = "Metabase"
)

Write-Host "======================================="
Write-Host " VALIDACION DE SERVICIO METABASE"
Write-Host "======================================="

$service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue

if (-not $service) {
    Write-Host "FAIL: No existe el servicio '$ServiceName'."
    exit 1
}

Write-Host "PASS: Servicio encontrado."
$service | Format-Table Name, DisplayName, Status, StartType -AutoSize

if ($service.Status -ne "Running") {
    Write-Host "OBSERVED: El servicio existe pero no está corriendo."
    Write-Host "Sugerencia: Start-Service -Name '$ServiceName'"
    exit 0
}

Write-Host "PASS: Servicio en ejecución."
exit 0
