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
    $global:overallStatus = "FAIL"
    Write-Host "FAIL: $Message"
}

function Mark-Observed($Message) {
    if ($global:overallStatus -ne "FAIL") {
        $global:overallStatus = "OBSERVED"
    }
    Write-Host "OBSERVED: $Message"
}

Write-Host "[1] Validando Java..."
$javaCmd = $null
if (Get-Command java -ErrorAction SilentlyContinue) {
    $javaCmd = "java"
} elseif ($env:JAVA_HOME -and (Test-Path "$env:JAVA_HOME\bin\java.exe")) {
    $javaCmd = "$env:JAVA_HOME\bin\java.exe"
    Write-Host "OBSERVED: java no esta en PATH - usando JAVA_HOME como fallback"
}

if ($javaCmd) {
    try {
        $javaOutput = & $javaCmd -version 2>&1
        Write-Host "PASS: Java responde."
        $javaOutput | ForEach-Object { Write-Host "  $_" }
    } catch {
        Mark-Fail "Java encontrado pero no responde."
    }
} else {
    Mark-Fail "Java no disponible - no encontrado en PATH ni en JAVA_HOME."
}

Write-Host ""
Write-Host "[2] Validando PostgreSQL..."
$pgServicio = Get-Service -Name "postgresql*" -ErrorAction SilentlyContinue
if ($pgServicio) {
    foreach ($svc in $pgServicio) {
        if ($svc.Status -eq "Running") {
            Write-Host "PASS: Servicio $($svc.Name) - Estado: Running"
        } else {
            Mark-Observed "Servicio $($svc.Name) encontrado pero no esta Running - Estado: $($svc.Status)"
        }
    }
} else {
    Mark-Observed "PostgreSQL no instalado - no se detecto ningun servicio postgresql*"
}

try {
    $tcp = New-Object System.Net.Sockets.TcpClient
    $tcp.Connect("127.0.0.1", 5432)
    $tcp.Close()
    Write-Host "PASS: Puerto 5432 escuchando en localhost"
} catch {
    if ($pgServicio) {
        Mark-Observed "Puerto 5432 no responde aunque se detecto servicio postgresql*"
    } else {
        Write-Host "OBSERVED: Puerto 5432 no responde - esperado si PostgreSQL no esta instalado"
    }
}

$psqlCmd = Get-Command psql -ErrorAction SilentlyContinue
if ($psqlCmd) {
    Write-Host "PASS: psql.exe en PATH - $($psqlCmd.Source)"
} else {
    $psqlFound = Get-ChildItem "C:\Program Files\PostgreSQL" -Recurse -Filter "psql.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($psqlFound) {
        Write-Host "OBSERVED: psql.exe no esta en PATH - encontrado en $($psqlFound.FullName)"
    } else {
        Write-Host "OBSERVED: psql.exe no encontrado en PATH ni en C:\Program Files\PostgreSQL"
    }
}

Write-Host ""
Write-Host "[3] Validando puerto $Port..."
try {
    $portUsage = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
    if ($portUsage) {
        Mark-Observed "El puerto $Port esta en uso."
        $portUsage | Select-Object LocalAddress, LocalPort, State, OwningProcess | Format-Table -AutoSize
    } else {
        Write-Host "PASS: Puerto $Port disponible."
    }
} catch {
    Mark-Observed "No se pudo verificar el puerto con Get-NetTCPConnection. Revisar permisos o version de Windows."
}

Write-Host ""
Write-Host "[4] Buscando servicio Metabase..."
try {
    $services = Get-Service | Where-Object {
        $_.Name -like $ServiceNamePattern -or $_.DisplayName -like $ServiceNamePattern
    }

    if ($services) {
        Write-Host "PASS: Servicio relacionado encontrado."
        $services | Format-Table Name, DisplayName, Status, StartType -AutoSize
    } else {
        Mark-Observed "No se encontro servicio asociado a Metabase. Puede ser normal si aun no fue instalado."
    }
} catch {
    Mark-Observed "No se pudo consultar servicios."
}

Write-Host ""
Write-Host "[5] Buscando metabase.jar..."
$jarPath = Join-Path $InstallPath "metabase.jar"
if (Test-Path $jarPath) {
    Write-Host "PASS: metabase.jar encontrado en $jarPath"
} else {
    Mark-Observed "metabase.jar no encontrado en $jarPath"
}

Write-Host ""
Write-Host "[6] Revisando variables de entorno MB_*..."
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
