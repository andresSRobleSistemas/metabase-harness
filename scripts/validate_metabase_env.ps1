param(
    [string]$InstallPath = ".",
    [int]$Port = 3000,
    [string]$ServiceNamePattern = "*Metabase*"
)

Write-Host "======================================="
Write-Host " VALIDACION DE ENTORNO METABASE"
Write-Host "======================================="
Write-Host "Fecha: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo: $env:COMPUTERNAME"
Write-Host ""

$overallStatus = "PASS"

function Mark-Fail($Message) {
    global:overallStatus = "FAIL"
    Write-Host "FAIL: $Message"
}

function Mark-Observed($Message) {
    if ($global:overallStatus -ne "FAIL") {
        $global:overallStatus = "OBSERVED"
    }
    Write-Host "OBSERVED: $Message"
}

Write-Host "[1] Validando Java..."
try {
    $javaOutput = java -version 2>&1
    Write-Host "PASS: Java responde."
    $javaOutput | ForEach-Object { Write-Host "  $_" }
} catch {
    Mark-Fail "Java no disponible o no está en PATH."
}

Write-Host ""
Write-Host "[2] Validando puerto $Port..."
try {
    $portUsage = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
    if ($portUsage) {
        Mark-Observed "El puerto $Port está en uso."
        $portUsage | Select-Object LocalAddress, LocalPort, State, OwningProcess | Format-Table -AutoSize
    } else {
        Write-Host "PASS: Puerto $Port disponible."
    }
} catch {
    Mark-Observed "No se pudo verificar el puerto con Get-NetTCPConnection. Revisar permisos o versión de Windows."
}

Write-Host ""
Write-Host "[3] Buscando servicio Metabase..."
try {
    $services = Get-Service | Where-Object {
        $_.Name -like $ServiceNamePattern -or $_.DisplayName -like $ServiceNamePattern
    }

    if ($services) {
        Write-Host "PASS: Servicio relacionado encontrado."
        $services | Format-Table Name, DisplayName, Status, StartType -AutoSize
    } else {
        Mark-Observed "No se encontró servicio asociado a Metabase. Puede ser normal si aún no fue instalado."
    }
} catch {
    Mark-Observed "No se pudo consultar servicios."
}

Write-Host ""
Write-Host "[4] Buscando metabase.jar..."
$jarPath = Join-Path $InstallPath "metabase.jar"
if (Test-Path $jarPath) {
    Write-Host "PASS: metabase.jar encontrado en $jarPath"
} else {
    Mark-Observed "metabase.jar no encontrado en $jarPath"
}

Write-Host ""
Write-Host "[5] Revisando variables de entorno MB_*..."
$mbVars = Get-ChildItem Env: | Where-Object { $_.Name -like "MB_*" }
if ($mbVars) {
    Write-Host "OBSERVED: Variables MB_* encontradas. Se muestran nombres, no valores sensibles:"
    $mbVars | ForEach-Object { Write-Host "  $($_.Name)=<REDACTED>" }
} else {
    Mark-Observed "No se encontraron variables MB_* en el entorno actual."
}

Write-Host ""
Write-Host "======================================="
Write-Host " RESULTADO FINAL: $overallStatus"
Write-Host "======================================="

if ($overallStatus -eq "FAIL") {
    exit 1
} else {
    exit 0
}
