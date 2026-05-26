param(
    [string]$JarPath     = "C:\metabase\app\metabase.jar",
    [string]$EnvFile     = "C:\metabase\config\metabase-env.ps1",
    [string]$ImportPath  = "C:\repos\metabase-template\export",
    [string]$ServiceName = "Metabase",
    [switch]$DryRun
)

Write-Host "======================================="
Write-Host " IMPORT TEMPLATE METABASE (nativo)"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se detiene ni importa nada."
    Write-Host ""
    Write-Host "--- PLAN DE EJECUCION ---"
    Write-Host "  [1] Verificar que $ImportPath existe y tiene contenido"
    Write-Host "  [2] Detener servicio   : $ServiceName"
    Write-Host "  [3] Cargar vars de BD  : $EnvFile"
    Write-Host "  [4] Ejecutar import    : java -jar $JarPath import $ImportPath"
    Write-Host "  [5] Iniciar servicio   : $ServiceName"
    Write-Host "  [6] Verificar /api/health en http://localhost:3000"
    Write-Host ""
    Write-Host "  Prerequisito manual (antes de ejecutar):"
    Write-Host "  git pull en C:\repos\metabase-template"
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

if (-not (Test-Path $ImportPath)) {
    Write-Host "FAIL: carpeta de import no encontrada en $ImportPath"
    Write-Host "  Ejecutar git pull en C:\repos\metabase-template primero."
    exit 1
}

$importCount = (Get-ChildItem $ImportPath -Recurse -File).Count
if ($importCount -eq 0) {
    Write-Host "FAIL: La carpeta $ImportPath existe pero esta vacia."
    Write-Host "  Verificar que el repo tiene contenido en export/ y que se hizo git pull."
    exit 1
}

Write-Host "  Import path  : $ImportPath"
Write-Host "  Archivos     : $importCount"
Write-Host ""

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

# Ejecutar import nativo
Write-Host ""
Write-Host "Ejecutando import nativo..."
Write-Host "  java -jar $JarPath import $ImportPath"
Write-Host ""

java -jar $JarPath import $ImportPath

$exitCode = $LASTEXITCODE

# Reiniciar servicio siempre, incluso si el import fallo
Write-Host ""
Write-Host "Iniciando servicio $ServiceName..."
try {
    Start-Service -Name $ServiceName -ErrorAction Stop
    Write-Host "  PASS: Servicio iniciado."
} catch {
    Write-Host "FAIL: No se pudo reiniciar el servicio."
    Write-Host "  $($_.Exception.Message)"
    exit 1
}

if ($exitCode -ne 0) {
    Write-Host ""
    Write-Host "FAIL: import termino con error (exit $exitCode)."
    Write-Host "  Revisar output arriba. Metabase fue reiniciado."
    exit 1
}

# Verificar health
Write-Host ""
Write-Host "Esperando que Metabase responda..."
$healthy = $false
for ($i = 1; $i -le 12; $i++) {
    Start-Sleep -Seconds 10
    try {
        $health = Invoke-RestMethod -Uri "http://localhost:3000/api/health" -Method GET -TimeoutSec 10
        if ($health.status -eq "ok") {
            $healthy = $true
            Write-Host "  PASS: /api/health ok en intento $i ($($i * 10) seg)"
            break
        }
    } catch {
        Write-Host "  Intento $i/12 - sin respuesta aun..."
    }
}

if (-not $healthy) {
    Write-Host "FAIL: Metabase no respondio en 2 minutos."
    Write-Host "  Revisar logs en C:\metabase\logs\"
    exit 1
}

Write-Host ""
Write-Host "======================================="
Write-Host " RESULTADO FINAL: PASS"
Write-Host "======================================="
Write-Host ""
Write-Host "Template importado correctamente en este servidor."
Write-Host ""
Write-Host "Validar visualmente en http://localhost:3000:"
Write-Host "  - Colecciones y preguntas del template presentes"
Write-Host "  - Tablas con display_name correcto"
Write-Host "  - Campos con descripcion y tipo semantico"
Write-Host ""
Write-Host "Registrar evidencia en progress/current.md."
