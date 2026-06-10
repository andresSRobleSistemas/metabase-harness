param(
    [string]$SqlHost = "",
    [int]$SqlPort = 1433
)

Write-Host "======================================="
Write-Host " VALIDACION PREREQUISITOS VM CLIENTE"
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

# A.1 Permisos de administrador
Write-Host "[A.1] Permisos de administrador..."
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if ($isAdmin) {
    Write-Host "PASS: Sesion con permisos de administrador local."
} else {
    Mark-Fail "Sesion sin permisos de administrador. Ejecutar PowerShell como Administrador."
}

# A.2 Version de Windows
Write-Host ""
Write-Host "[A.2] Version de Windows Server..."
$os     = Get-CimInstance Win32_OperatingSystem
$build  = [int]$os.BuildNumber
$caption = $os.Caption
if ($build -ge 14393) {
    Write-Host "PASS: $caption (build $build) - Windows Server 2016 o superior."
} else {
    Mark-Fail "$caption (build $build) - Se requiere Windows Server 2016 o superior (build >= 14393)."
}

# A.3 RAM libre
Write-Host ""
Write-Host "[A.3] RAM libre..."
$freeRamGB = [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1048576, 1)
if ($freeRamGB -ge 4) {
    Write-Host "PASS: RAM libre $freeRamGB GB (recomendado >= 4 GB)."
} elseif ($freeRamGB -ge 2) {
    Mark-Observed "RAM libre $freeRamGB GB - minimo cubierto (2 GB), recomendado 4 GB."
} else {
    Mark-Observed "RAM libre $freeRamGB GB - por debajo del recomendado (2 GB)."
    Write-Host "  WARN: En VMs con servicios en produccion es normal. Si Metabase no arranca"
    Write-Host "  revisar C:\metabase\logs\metabase-stderr.log por errores de memoria."
}

# A.4 Disco C: libre
Write-Host ""
Write-Host "[A.4] Espacio en disco C:..."
$freeGB = [math]::Round((Get-PSDrive C).Free / 1GB, 1)
if ($freeGB -ge 20) {
    Write-Host "PASS: Disco C: libre $freeGB GB (recomendado >= 20 GB)."
} elseif ($freeGB -ge 10) {
    Mark-Observed "Disco C: libre $freeGB GB - minimo cubierto (10 GB), recomendado 20 GB."
} else {
    Mark-Fail "Espacio insuficiente en C: $freeGB GB libres - minimo requerido 10 GB."
}

# A.5 Conectividad SQL Server
Write-Host ""
if ($SqlHost -ne "") {
    Write-Host "[A.5] Conectividad a SQL Server ($SqlHost`:$SqlPort)..."
    $conn = Test-NetConnection -ComputerName $SqlHost -Port $SqlPort -WarningAction SilentlyContinue -ErrorAction SilentlyContinue
    if ($conn.TcpTestSucceeded) {
        Write-Host "PASS: SQL Server accesible en $SqlHost`:$SqlPort."
    } else {
        Mark-Fail "No se puede conectar a $SqlHost`:$SqlPort. Verificar firewall y rutas de red."
    }
} else {
    Write-Host "[A.5] Conectividad SQL Server - OMITIDO (no se paso -SqlHost)."
    Mark-Observed "Pasar -SqlHost <HOST> para validar conectividad al SQL Server del cliente."
}

# A.6 Puerto 3000 (manual)
Write-Host ""
Write-Host "[A.6] Puerto 3000/TCP desde red interna..."
Write-Host "INFO: Verificacion manual requerida."
Write-Host "  Confirmar con el area de redes que el puerto 3000 es accesible"
Write-Host "  desde las IPs de usuarios internos (firewall o ACL)."

Write-Host ""
Write-Host "======================================="
Write-Host " RESULTADO FINAL: $overallStatus"
Write-Host "======================================="

if ($overallStatus -eq "FAIL") {
    exit 1
} else {
    exit 0
}
