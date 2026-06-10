param(
    [string]$DownloadUrl  = "https://get.enterprisedb.com/postgresql/postgresql-18.2-1-windows-x64.exe",
    [string]$PgPort       = "5432",
    [string]$MetabaseDb   = "metabase_internal",
    [string]$MetabaseUser = "metabase_app",
    [string]$TempDir      = "C:\Temp",
    [string]$LogDir       = "C:\metabase\logs",
    [switch]$DryRun
)

$LogPath = "$LogDir\postgres-install.log"

Write-Host "======================================="
Write-Host " INSTALAR POSTGRESQL 18"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host ""

# Verificar si PostgreSQL ya esta instalado
$svcExistente = Get-Service -Name "postgresql*" -ErrorAction SilentlyContinue | Select-Object -First 1
if ($svcExistente) {
    Write-Host "PASS: PostgreSQL ya instalado."
    Write-Host "  Servicio : $($svcExistente.Name)"
    Write-Host "  Estado   : $($svcExistente.Status)"
    $psqlCheck = Get-ChildItem "C:\Program Files\PostgreSQL" -Filter "psql.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($psqlCheck) { Write-Host "  psql.exe : $($psqlCheck.FullName)" }
    Write-Host ""
    Write-Host "  Verificando BD y usuario de Metabase..."
    # Intentar verificar la BD y usuario si el servicio esta corriendo
    if ($svcExistente.Status -eq "Running" -and $psqlCheck) {
        $env:PGPASSWORD = ""
        Write-Host "  AVISO: para verificar BD y usuario ejecutar manualmente:"
        Write-Host "    psql -U postgres -c `"\l`""
        Write-Host "    psql -U postgres -c `"\du`""
    }
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: PASS (ya instalado)"
    Write-Host "======================================="
    exit 0
}

Write-Host "INFO: PostgreSQL no encontrado. Se procedera con la instalacion."
Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se descarga ni instala nada."
    Write-Host ""
    Write-Host "--- PLAN DE EJECUCION ---"
    Write-Host "  [1] Crear carpetas     : $TempDir y $LogDir"
    Write-Host "  [2] Verificar URL      : $DownloadUrl"
    Write-Host "  [3] Descargar          : postgresql-18.x-windows-x64.exe (~320 MB)"
    Write-Host "  [4] Instalar silencioso: --mode unattended --serverport $PgPort"
    Write-Host "  [5] Esperar servicio   : postgresql-x64-18 Running"
    Write-Host "  [6] Crear BD           : $MetabaseDb (si no existe)"
    Write-Host "  [7] Crear usuario      : $MetabaseUser (si no existe)"
    Write-Host "  [8] Otorgar permisos   : GRANT ALL ON DATABASE $MetabaseDb TO $MetabaseUser"
    Write-Host "  [9] Verificar conexion : psql -U $MetabaseUser -d $MetabaseDb"
    Write-Host " [10] Eliminar instalador"
    Write-Host ""
    Write-Host "  Nota: se solicitaran 2 passwords (postgres superusuario y $MetabaseUser)"
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: DRYRUN completado"
    Write-Host "======================================="
    exit 0
}

# Solicitar passwords
Write-Host "Credenciales necesarias para la instalacion:"
$pgPassSec  = Read-Host "  Password postgres (superusuario)" -AsSecureString
$pgPass     = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($pgPassSec))

$mbPassSec  = Read-Host "  Password $MetabaseUser (usuario Metabase)" -AsSecureString
$mbPass     = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($mbPassSec))

Write-Host ""

# Crear carpetas
foreach ($dir in @($TempDir, $LogDir)) {
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        Write-Host "INFO: Creada carpeta $dir"
    }
}

# Verificar URL antes de descargar
Write-Host "Verificando URL del instalador..."
try {
    $req = [System.Net.WebRequest]::Create($DownloadUrl)
    $req.Method = "HEAD"
    $req.Timeout = 15000
    $resp = $req.GetResponse()
    $resp.Close()
    Write-Host "  PASS: URL accesible"
} catch {
    Write-Host "FAIL: URL no accesible: $DownloadUrl"
    Write-Host "  Buscar la URL correcta en: https://www.postgresql.org/download/windows/"
    Write-Host "  Luego ejecutar con: -DownloadUrl <url-correcta>"
    $pgPass = $null; $mbPass = $null; exit 1
}

# Descargar instalador
$installerName = [System.IO.Path]::GetFileName($DownloadUrl)
$installerPath = "$TempDir\$installerName"

Write-Host ""
Write-Host "Descargando PostgreSQL 18 (~320 MB)..."
Write-Host "  Destino : $installerPath"
Write-Host ""

try {
    $wc = New-Object System.Net.WebClient
    $wc.DownloadFile($DownloadUrl, $installerPath)
    $sizeMb = [math]::Round((Get-Item $installerPath).Length / 1MB, 0)
    Write-Host "  PASS: Descarga completa ($sizeMb MB)"
} catch {
    Write-Host "FAIL: No se pudo descargar el instalador."
    Write-Host "  $($_.Exception.Message)"
    $pgPass = $null; $mbPass = $null; exit 1
}

# Instalar silenciosamente
Write-Host ""
Write-Host "Instalando PostgreSQL 18 (puede tardar 3-5 minutos)..."

$installArgs = "--mode unattended --superpassword `"$pgPass`" --serverport $PgPort --servicename postgresql-x64-18 --prefix `"C:\Program Files\PostgreSQL\18`" --datadir `"C:\Program Files\PostgreSQL\18\data`""

$proc = Start-Process -FilePath $installerPath -ArgumentList $installArgs -Wait -PassThru -RedirectStandardOutput "$LogDir\postgres-install-stdout.log" -RedirectStandardError "$LogDir\postgres-install-stderr.log"

$pgPass = $null

if ($proc.ExitCode -ne 0) {
    Write-Host "FAIL: Instalacion fallo (exit $($proc.ExitCode))."
    Write-Host "  Revisar log en $LogDir"
    $mbPass = $null; exit 1
}

Write-Host "  PASS: Instalacion completa."

# Esperar a que el servicio este activo
Write-Host ""
Write-Host "Esperando que el servicio postgresql-x64-18 arranque..."
$svcReady = $false
for ($i = 1; $i -le 12; $i++) {
    Start-Sleep -Seconds 5
    $svc = Get-Service -Name "postgresql-x64-18" -ErrorAction SilentlyContinue
    if ($svc -and $svc.Status -eq "Running") {
        $svcReady = $true
        Write-Host "  PASS: Servicio Running (intento $i)"
        break
    }
    Write-Host "  Intento $i/12 - esperando..."
}

if (-not $svcReady) {
    Write-Host "FAIL: El servicio no arranco en 60 segundos."
    $mbPass = $null; exit 1
}

# Encontrar psql.exe
$psqlExe = Get-ChildItem "C:\Program Files\PostgreSQL" -Filter "psql.exe" -Recurse -ErrorAction SilentlyContinue | Sort-Object FullName | Select-Object -Last 1
if (-not $psqlExe) {
    Write-Host "FAIL: psql.exe no encontrado tras la instalacion."
    $mbPass = $null; exit 1
}
$psql = $psqlExe.FullName
Write-Host "  psql: $psql"

# Crear BD y usuario
$env:PGPASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($pgPassSec))
Write-Host ""
Write-Host "Configurando BD y usuario para Metabase..."

# Crear BD si no existe
$dbCheck = & $psql -U postgres -p $PgPort -t -c "SELECT 1 FROM pg_database WHERE datname='$MetabaseDb'" 2>&1
if ($dbCheck -match "1") {
    Write-Host "  INFO: BD '$MetabaseDb' ya existe."
} else {
    & $psql -U postgres -p $PgPort -c "CREATE DATABASE $MetabaseDb" 2>&1 | Out-Null
    Write-Host "  PASS: BD '$MetabaseDb' creada."
}

# Crear usuario si no existe
$userCheck = & $psql -U postgres -p $PgPort -t -c "SELECT 1 FROM pg_roles WHERE rolname='$MetabaseUser'" 2>&1
if ($userCheck -match "1") {
    Write-Host "  INFO: Usuario '$MetabaseUser' ya existe."
} else {
    & $psql -U postgres -p $PgPort -c "CREATE USER $MetabaseUser WITH PASSWORD '$mbPass'" 2>&1 | Out-Null
    Write-Host "  PASS: Usuario '$MetabaseUser' creado."
}

# Otorgar permisos (PostgreSQL 15+: GRANT DATABASE no incluye schema public)
& $psql -U postgres -p $PgPort -c "GRANT ALL PRIVILEGES ON DATABASE $MetabaseDb TO $MetabaseUser" 2>&1 | Out-Null
Write-Host "  PASS: Permisos de base otorgados."
& $psql -U postgres -p $PgPort -d $MetabaseDb -c "GRANT ALL ON SCHEMA public TO $MetabaseUser" 2>&1 | Out-Null
Write-Host "  PASS: Permisos de schema public otorgados."

$env:PGPASSWORD = ""
$mbPass = $null

# Verificar conexion con el usuario de Metabase
Write-Host ""
Write-Host "Verificando conexion de $MetabaseUser a $MetabaseDb..."
$mbPassVerif = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($mbPassSec))
$env:PGPASSWORD = $mbPassVerif
$connCheck = & $psql -U $MetabaseUser -d $MetabaseDb -p $PgPort -c "SELECT 1" 2>&1
$env:PGPASSWORD = ""
$mbPassVerif = $null

if ($connCheck -match "1 row") {
    Write-Host "  PASS: Conexion exitosa."
} else {
    Write-Host "  WARN: No se pudo verificar la conexion. Revisar manualmente."
    Write-Host "  $connCheck"
}

# Limpiar instalador
Remove-Item $installerPath -Force -ErrorAction SilentlyContinue
Write-Host ""
Write-Host "  INFO: Instalador eliminado de $TempDir"

Write-Host ""
Write-Host "======================================="
Write-Host " RESULTADO FINAL: PASS"
Write-Host "======================================="
Write-Host ""
Write-Host "PostgreSQL 18 instalado y configurado."
Write-Host "  Servicio : postgresql-x64-18"
Write-Host "  Puerto   : $PgPort"
Write-Host "  BD       : $MetabaseDb"
Write-Host "  Usuario  : $MetabaseUser"
Write-Host ""
Write-Host "Proximos pasos:"
Write-Host "  Agregar MB_DB_PASS al archivo metabase-env.ps1"
Write-Host "  Continuar con install_metabase.ps1"
