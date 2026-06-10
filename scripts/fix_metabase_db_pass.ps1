param(
    [string]$EnvFile  = "C:\metabase\config\metabase-env.ps1",
    [string]$PsqlPath = "C:\Program Files\PostgreSQL\18\bin\psql.exe",
    [string]$PgUser   = "metabase_app"
)

Write-Host "======================================="
Write-Host " FIX: Sincronizar password metabase_app"
Write-Host "======================================="
Write-Host ""

if (-not (Test-Path $EnvFile)) {
    Write-Host "FAIL: No se encuentra $EnvFile"
    exit 1
}

if (-not (Test-Path $PsqlPath)) {
    $PsqlPath = "C:\Program Files\PostgreSQL\18\pgAdmin 4\runtime\psql.exe"
    if (-not (Test-Path $PsqlPath)) {
        Write-Host "FAIL: psql.exe no encontrado."
        exit 1
    }
}

# Leer MB_DB_PASS desde metabase-env.ps1 sin mostrarla
. $EnvFile
$dbPass = $env:MB_DB_PASS
if (-not $dbPass) {
    Write-Host "FAIL: MB_DB_PASS no encontrada en $EnvFile"
    exit 1
}
Write-Host "  PASS: MB_DB_PASS leida desde $EnvFile"

# Password postgres superusuario
$pgSecure = Read-Host "  Password de postgres (superusuario)" -AsSecureString
$pgPass   = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto(
                [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($pgSecure))

# Escapar comilla simple
$dbPassEsc = $dbPass.Replace("'", "''")

Write-Host "[1] Actualizando password de $PgUser en PostgreSQL..."
$env:PGPASSWORD = $pgPass
$result = & $PsqlPath -U postgres -c "ALTER USER $PgUser WITH PASSWORD '$dbPassEsc';" 2>&1
$env:PGPASSWORD = $null
$pgPass = $null

if ($LASTEXITCODE -ne 0) {
    Write-Host "FAIL: No se pudo actualizar la password."
    Write-Host "  Verificar password de postgres superusuario."
    Write-Host "  $result"
    $dbPass = $null; $dbPassEsc = $null
    exit 1
}
Write-Host "  PASS: Password de $PgUser actualizada en PostgreSQL."

$dbPass = $null; $dbPassEsc = $null

Write-Host "[2] Reiniciando servicio Metabase..."
try {
    Restart-Service "Metabase" -Force -ErrorAction Stop
    Write-Host "  PASS: Servicio reiniciado."
} catch {
    Write-Host "FAIL: No se pudo reiniciar el servicio."
    Write-Host "  $($_.Exception.Message)"
    exit 1
}

Write-Host "[3] Esperando respuesta en /api/health..."
$ok = $false
for ($i = 1; $i -le 24; $i++) {
    Start-Sleep -Seconds 5
    try {
        $h = Invoke-RestMethod -Uri "http://localhost:3000/api/health" -TimeoutSec 5
        if ($h.status -eq "ok") { $ok = $true; break }
    } catch {}
    Write-Host "  Intento $i/24..."
}

if ($ok) {
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: PASS"
    Write-Host "======================================="
    Write-Host "  Metabase responde en /api/health."
    Write-Host "  Continuar con el bootstrap desde Fase 4."
} else {
    Write-Host ""
    Write-Host "FAIL: Metabase no respondio. Revisar C:\metabase\logs\metabase-stderr.log"
    exit 1
}
