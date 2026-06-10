param(
    [string]$PgData   = "C:\Program Files\PostgreSQL\18\data",
    [string]$PsqlPath = "C:\Program Files\PostgreSQL\18\bin\psql.exe",
    [string]$EnvFile  = "C:\metabase\config\metabase-env.ps1",
    [string]$AppUser  = "metabase_app",
    [int]   $PgPort   = 5432
)

Write-Host "======================================="
Write-Host " FIX: Reset passwords PostgreSQL"
Write-Host "======================================="
Write-Host ""

$hbaFile   = "$PgData\pg_hba.conf"
$hbaBackup = "$PgData\pg_hba.conf.bak"
$svcName   = "postgresql-x64-18"

if (-not (Test-Path $PsqlPath)) {
    $PsqlPath = "C:\Program Files\PostgreSQL\18\pgAdmin 4\runtime\psql.exe"
    if (-not (Test-Path $PsqlPath)) {
        Write-Host "FAIL: psql.exe no encontrado."
        exit 1
    }
}
if (-not (Test-Path $hbaFile)) {
    Write-Host "FAIL: pg_hba.conf no encontrado en $PgData"; exit 1
}
if (-not (Test-Path $EnvFile)) {
    Write-Host "FAIL: $EnvFile no encontrado."; exit 1
}

# Leer MB_DB_PASS actual sin mostrarla
. $EnvFile
$appPass = $env:MB_DB_PASS
if (-not $appPass) {
    Write-Host "FAIL: MB_DB_PASS no encontrada en $EnvFile"; exit 1
}
Write-Host "  PASS: MB_DB_PASS leida desde $EnvFile"

$pgSecure = Read-Host "  Nueva password para postgres (superusuario)" -AsSecureString
$pgPass   = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto(
                [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($pgSecure))
Write-Host ""

function Wait-Port {
    param([int]$Port, [int]$Intentos = 12)
    for ($i = 1; $i -le $Intentos; $i++) {
        Start-Sleep -Seconds 5
        try {
            $t = New-Object System.Net.Sockets.TcpClient
            $t.Connect("127.0.0.1", $Port)
            $t.Close()
            return $true
        } catch {}
        Write-Host "  Esperando PostgreSQL... intento $i/$Intentos"
    }
    return $false
}

# [1] Backup pg_hba.conf
Write-Host "[1] Backup de pg_hba.conf..."
Copy-Item $hbaFile $hbaBackup -Force
Write-Host "  PASS: Backup en $hbaBackup"

# [2] Cambiar a trust
Write-Host "[2] Habilitando trust temporalmente..."
$hba = [System.IO.File]::ReadAllText($hbaFile)
$hba = $hba -replace '(host\s+all\s+all\s+127\.0\.0\.1/32\s+)\S+', '${1}trust'
$hba = $hba -replace '(host\s+all\s+all\s+::1/128\s+)\S+',         '${1}trust'
[System.IO.File]::WriteAllText($hbaFile, $hba)
if ((Get-Content $hbaFile -Raw) -match 'trust') {
    Write-Host "  PASS: pg_hba.conf actualizado (trust verificado)."
} else {
    Write-Host "FAIL: pg_hba.conf no contiene trust - revisar formato del archivo."
    Copy-Item $hbaBackup $hbaFile -Force
    exit 1
}

# [3] Stop + Start PostgreSQL
Write-Host "[3] Reiniciando PostgreSQL (trust)..."
Stop-Service $svcName -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 3
Start-Service $svcName -ErrorAction SilentlyContinue

$pgOk = Wait-Port -Port $PgPort -Intentos 12
if (-not $pgOk) {
    Write-Host "FAIL: PostgreSQL no levanto en 60 segundos."
    Write-Host "  Restaurando pg_hba.conf..."
    Copy-Item $hbaBackup $hbaFile -Force
    Start-Service $svcName -ErrorAction SilentlyContinue
    $pgPass = $null; $appPass = $null
    exit 1
}
Write-Host "  PASS: PostgreSQL escuchando en puerto $PgPort"

# [4] Resetear passwords
Write-Host "[4] Reseteando passwords..."
$pgPassEsc  = $pgPass.Replace("'", "''")
$appPassEsc = $appPass.Replace("'", "''")

$env:PGPASSWORD = ""
& $PsqlPath -U postgres -h 127.0.0.1 -c "ALTER USER postgres WITH PASSWORD '$pgPassEsc';" 2>&1 | Write-Host
& $PsqlPath -U postgres -h 127.0.0.1 -c "ALTER USER $AppUser WITH PASSWORD '$appPassEsc';" 2>&1 | Write-Host
$env:PGPASSWORD = $null
$pgPassEsc = $null; $pgPass = $null; $appPassEsc = $null; $appPass = $null
Write-Host "  PASS: Passwords actualizadas."

# [5] Restaurar pg_hba.conf
Write-Host "[5] Restaurando pg_hba.conf..."
Copy-Item $hbaBackup $hbaFile -Force
Write-Host "  PASS: pg_hba.conf restaurado."

# [6] Reiniciar PostgreSQL con auth normal
Write-Host "[6] Reiniciando PostgreSQL (auth normal)..."
Stop-Service $svcName -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 3
Start-Service $svcName -ErrorAction SilentlyContinue

$pgOk2 = Wait-Port -Port $PgPort -Intentos 12
if (-not $pgOk2) {
    Write-Host "FAIL: PostgreSQL no levanto tras restaurar pg_hba.conf."; exit 1
}
Write-Host "  PASS: PostgreSQL listo."

# [7] Reiniciar Metabase
Write-Host "[7] Reiniciando servicio Metabase..."
try {
    Restart-Service "Metabase" -Force -ErrorAction Stop
    Write-Host "  PASS: Servicio Metabase reiniciado."
} catch {
    Write-Host "FAIL: No se pudo reiniciar Metabase."; Write-Host "  $($_.Exception.Message)"; exit 1
}

Write-Host "[8] Esperando respuesta en /api/health..."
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
    Write-Host "  Continuar bootstrap: -SkipJava -SkipPostgres -SkipMetabase"
} else {
    Write-Host "FAIL: Metabase no respondio. Revisar C:\metabase\logs\metabase-stderr.log"
    exit 1
}
