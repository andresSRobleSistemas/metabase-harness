param(
    [string]$PgPort       = "5432",
    [string]$MetabaseDb   = "metabase_internal",
    [string]$MetabaseUser = "metabase_app"
)

Write-Host "======================================="
Write-Host " FIX: GRANT schema public (PostgreSQL 15+)"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host ""
Write-Host "Problema: GRANT ALL ON DATABASE no incluye permisos sobre schema public"
Write-Host "  desde PostgreSQL 15. Metabase falla con 'permission denied for schema public'."
Write-Host ""

$psqlExe = Get-ChildItem "C:\Program Files\PostgreSQL" -Filter "psql.exe" -Recurse -ErrorAction SilentlyContinue | Sort-Object FullName | Select-Object -Last 1
if (-not $psqlExe) {
    Write-Host "FAIL: psql.exe no encontrado en C:\Program Files\PostgreSQL"
    exit 1
}
$psql = $psqlExe.FullName
Write-Host "psql: $psql"
Write-Host ""

$pgPassSec = Read-Host "Password postgres (superusuario)" -AsSecureString
$pgPass    = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($pgPassSec))

Write-Host ""
Write-Host "Deteniendo servicio Metabase..."
Stop-Service -Name "Metabase" -ErrorAction SilentlyContinue
Start-Sleep -Seconds 3

$env:PGPASSWORD = $pgPass
$result = & $psql -U postgres -p $PgPort -d $MetabaseDb -c "GRANT ALL ON SCHEMA public TO $MetabaseUser" 2>&1
$env:PGPASSWORD = ""
$pgPass = $null

if ($result -match "GRANT") {
    Write-Host "PASS: GRANT aplicado."
} else {
    Write-Host "WARN: Resultado inesperado:"
    Write-Host "  $result"
    Write-Host "Continuar de todas formas..."
}

Write-Host ""
Write-Host "Iniciando servicio Metabase..."
Start-Service -Name "Metabase"

Write-Host ""
Write-Host "Esperando /api/health (hasta 2 minutos)..."
$healthy = $false
for ($i = 1; $i -le 24; $i++) {
    Start-Sleep -Seconds 5
    try {
        $resp = Invoke-RestMethod -Uri "http://localhost:3000/api/health" -Method GET -TimeoutSec 5
        if ($resp.status -eq "ok") {
            $healthy = $true
            Write-Host "PASS: Metabase respondio en intento $i ($($i * 5) seg)"
            break
        }
    } catch {
        Write-Host "  Intento $i/24..."
    }
}

if ($healthy) {
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: PASS"
    Write-Host "======================================="
    Write-Host ""
    Write-Host "Metabase activo. Proximos pasos:"
    Write-Host "  Fase 8: Completar wizard en navegador http://localhost:3000"
    Write-Host "  Fase 12: Ejecutar run_smoke_tests.ps1"
} else {
    Write-Host ""
    Write-Host "FAIL: Metabase no respondio en 120 segundos."
    Write-Host "  Revisar logs en C:\metabase\logs\"
}
