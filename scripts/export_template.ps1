param(
    [string]$JarPath     = "C:\metabase\app\metabase.jar",
    [string]$EnvFile     = "C:\metabase\config\metabase-env.ps1",
    [string]$ExportPath  = "C:\repos\metabase-template\export",
    [string]$ServiceName = "Metabase",
    [switch]$DryRun
)

Write-Host "======================================="
Write-Host " EXPORT TEMPLATE METABASE (nativo)"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se detiene ni exporta nada."
    Write-Host ""
    Write-Host "--- PLAN DE EJECUCION ---"
    Write-Host "  [1] Detener servicio   : $ServiceName"
    Write-Host "  [2] Cargar vars de BD  : $EnvFile"
    Write-Host "  [3] Ejecutar export    : java -jar $JarPath export $ExportPath"
    Write-Host "  [4] Iniciar servicio   : $ServiceName"
    Write-Host "  [5] Verificar /api/health en http://localhost:3000"
    Write-Host ""
    Write-Host "  Proximos pasos manuales tras el export:"
    Write-Host "  cd C:\repos\metabase-template"
    Write-Host "  git status"
    Write-Host "  git add export/"
    Write-Host "  git commit -m 'export: <descripcion>'"
    Write-Host "  git push"
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: DRYRUN completado"
    Write-Host "======================================="
    exit 0
}

# Verificar dependencias
if (-not (Test-Path $JarPath)) {
    Write-Host "FAIL: metabase.jar no encontrado en $JarPath"
    exit 1
}

if (-not (Test-Path $EnvFile)) {
    Write-Host "FAIL: archivo de variables no encontrado en $EnvFile"
    exit 1
}

# Crear carpeta export si no existe
if (-not (Test-Path $ExportPath)) {
    New-Item -ItemType Directory -Path $ExportPath -Force | Out-Null
    Write-Host "INFO: Creada carpeta $ExportPath"
}

# Detener servicio
Write-Host "Deteniendo servicio $ServiceName..."
try {
    Stop-Service -Name $ServiceName -Force -ErrorAction Stop
    Write-Host "  PASS: Servicio detenido."
} catch {
    Write-Host "FAIL: No se pudo detener el servicio."
    Write-Host "  $($_.Exception.Message)"
    exit 1
}

# Cargar variables de entorno de BD
Write-Host ""
Write-Host "Cargando variables de BD desde $EnvFile..."
. $EnvFile
Write-Host "  PASS: Variables cargadas."

# Ejecutar export nativo
Write-Host ""
Write-Host "Ejecutando export nativo..."
Write-Host "  java -jar $JarPath export $ExportPath"
Write-Host ""

java -jar $JarPath export $ExportPath

$exitCode = $LASTEXITCODE

# Reiniciar servicio siempre, incluso si el export fallo
Write-Host ""
Write-Host "Iniciando servicio $ServiceName..."
try {
    Start-Service -Name $ServiceName -ErrorAction Stop
    Write-Host "  PASS: Servicio iniciado."
} catch {
    Write-Host "WARN: No se pudo reiniciar el servicio."
    Write-Host "  $($_.Exception.Message)"
}

# Verificar health
Write-Host ""
Write-Host "Verificando /api/health..."
Start-Sleep -Seconds 10
try {
    $health = Invoke-RestMethod -Uri "http://localhost:3000/api/health" -Method GET -TimeoutSec 15
    if ($health.status -eq "ok") {
        Write-Host "  PASS: Metabase activo."
    }
} catch {
    Write-Host "  WARN: Metabase no respondio aun. Verificar manualmente."
}

if ($exitCode -ne 0) {
    Write-Host ""
    Write-Host "FAIL: export termino con error (exit $exitCode)."
    exit 1
}

# Contar archivos exportados
$exportCount = (Get-ChildItem $ExportPath -Recurse -File).Count
Write-Host ""
Write-Host "======================================="
Write-Host " RESULTADO FINAL: PASS"
Write-Host "======================================="
Write-Host ""
Write-Host "Export generado en: $ExportPath"
Write-Host "Archivos exportados: $exportCount"
Write-Host ""
Write-Host "Proximos pasos:"
Write-Host "  cd C:\repos\metabase-template"
Write-Host "  git status"
Write-Host "  git add export/"
Write-Host "  git commit -m 'export: <descripcion>'"
Write-Host "  git push"
