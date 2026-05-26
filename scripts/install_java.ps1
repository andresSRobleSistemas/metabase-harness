param(
    [string]$TempDir  = "C:\Temp",
    [string]$LogDir   = "C:\metabase\logs",
    [switch]$DryRun
)

$AssetsUrl = "https://api.adoptium.net/v3/assets/latest/21/hotspot?architecture=x64&image_type=jdk&os=windows&vendor=eclipse"
$LogPath   = "$LogDir\java-install.log"

Write-Host "======================================="
Write-Host " INSTALAR JAVA 21 (Temurin)"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host ""

# Verificar si Java 21 ya esta instalado
$javaExe = Get-Command java -ErrorAction SilentlyContinue
if ($javaExe) {
    $versionLine = & java -version 2>&1 | Select-Object -First 1
    if ($versionLine -match '"21\.') {
        Write-Host "PASS: Java 21 ya instalado."
        Write-Host "  $versionLine"
        $javaHome = [System.Environment]::GetEnvironmentVariable("JAVA_HOME", "Machine")
        if ($javaHome) { Write-Host "  JAVA_HOME: $javaHome" }
        Write-Host ""
        Write-Host "======================================="
        Write-Host " RESULTADO FINAL: PASS (ya instalado)"
        Write-Host "======================================="
        exit 0
    } else {
        Write-Host "INFO: Java encontrado pero no es version 21: $versionLine"
        Write-Host "  Se procedera con la instalacion de Java 21."
    }
} else {
    Write-Host "INFO: Java no encontrado en PATH. Se procedera con la instalacion."
}

Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se descarga ni instala nada."
    Write-Host ""
    Write-Host "--- PLAN DE EJECUCION ---"
    Write-Host "  [1] Crear carpetas      : $TempDir y $LogDir"
    Write-Host "  [2] Consultar API       : $AssetsUrl"
    Write-Host "  [3] Descargar MSI       : URL del instalador obtenida de la API"
    Write-Host "  [4] Instalar silencioso : msiexec /quiet con JAVA_HOME y PATH automaticos"
    Write-Host "  [5] Log instalacion     : $LogPath"
    Write-Host "  [6] Verificar           : java -version debe mostrar 21.x"
    Write-Host "  [7] Eliminar MSI        : $TempDir\<nombre>.msi"
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: DRYRUN completado"
    Write-Host "======================================="
    exit 0
}

# Crear carpetas necesarias
foreach ($dir in @($TempDir, $LogDir)) {
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        Write-Host "INFO: Creada carpeta $dir"
    }
}

# Obtener URL del MSI desde la API de Adoptium
Write-Host "Consultando Adoptium API para obtener URL del instalador MSI..."
try {
    $assets    = Invoke-RestMethod -Uri $AssetsUrl -Method GET -TimeoutSec 30
    $installer = $assets[0].binary.installer
    if (-not $installer -or -not $installer.link) {
        throw "No se encontro instalador MSI en la respuesta de la API."
    }
    $MsiUrl  = $installer.link
    $MsiName = $installer.name
    $MsiPath = "$TempDir\$MsiName"
    Write-Host "  PASS: $MsiName"
} catch {
    Write-Host "FAIL: No se pudo obtener la URL del instalador."
    Write-Host "  $($_.Exception.Message)"
    exit 1
}

# Descargar MSI
Write-Host ""
Write-Host "Descargando Java 21 Temurin (~190 MB)..."
Write-Host "  Destino : $MsiPath"
Write-Host ""

try {
    $wc = New-Object System.Net.WebClient
    $wc.DownloadFile($MsiUrl, $MsiPath)
    $msiSize = [math]::Round((Get-Item $MsiPath).Length / 1MB, 0)
    Write-Host "  PASS: Descarga completa ($msiSize MB)"
} catch {
    Write-Host "FAIL: No se pudo descargar el instalador."
    Write-Host "  $($_.Exception.Message)"
    exit 1
}

# Instalar silenciosamente
Write-Host ""
Write-Host "Instalando Java 21 (esto puede tardar 2-3 minutos)..."

$msiArgs = @(
    "/i", $MsiPath,
    "/quiet",
    "/norestart",
    "ADDLOCAL=FeatureMain,FeatureEnvironment,FeatureJarFileRunWith,FeatureJavaHome",
    "/log", $LogPath
)

$proc = Start-Process -FilePath "msiexec.exe" -ArgumentList $msiArgs -Wait -PassThru

if ($proc.ExitCode -ne 0) {
    Write-Host "FAIL: Instalacion fallo (exit $($proc.ExitCode))."
    Write-Host "  Revisar log en $LogPath"
    exit 1
}

Write-Host "  PASS: msiexec completo."

# Refrescar PATH en sesion actual
$env:Path      = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
$env:JAVA_HOME = [System.Environment]::GetEnvironmentVariable("JAVA_HOME", "Machine")

# Verificar
Write-Host ""
Write-Host "Verificando instalacion..."
$javaExe = Get-Command java -ErrorAction SilentlyContinue
if (-not $javaExe) {
    Write-Host "FAIL: java.exe no encontrado en PATH tras la instalacion."
    Write-Host "  Abrir nueva consola e intentar: java -version"
    exit 1
}

$versionLine = & java -version 2>&1 | Select-Object -First 1
if ($versionLine -match '"21\.') {
    Write-Host "  PASS: $versionLine"
    Write-Host "  JAVA_HOME: $env:JAVA_HOME"
} else {
    Write-Host "FAIL: Java instalado pero version inesperada: $versionLine"
    exit 1
}

# Limpiar MSI
Remove-Item $MsiPath -Force -ErrorAction SilentlyContinue
Write-Host "  INFO: MSI eliminado de $TempDir"

Write-Host ""
Write-Host "======================================="
Write-Host " RESULTADO FINAL: PASS"
Write-Host "======================================="
Write-Host ""
Write-Host "Java 21 instalado correctamente."
Write-Host "JAVA_HOME: $env:JAVA_HOME"
Write-Host ""
Write-Host "Nota: abrir nueva consola para que PATH quede activo en todas las sesiones."
