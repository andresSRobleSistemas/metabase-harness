param(
    [string]$BaseUrl     = "http://localhost:3000",
    [string]$InstallPath = "C:\metabase\app",
    [int]   $DatabaseId  = 2,
    [switch]$DryRun
)

Write-Host "======================================="
Write-Host " SMOKE TESTS METABASE"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host "URL    : $BaseUrl"
Write-Host "DB ID  : $DatabaseId"
Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se ejecutan checks."
    Write-Host ""
    Write-Host "--- CHECKS A EJECUTAR ---"
    Write-Host "  [1] Servicio Windows 'Metabase' - Running"
    Write-Host "  [2] metabase.jar en $InstallPath"
    Write-Host "  [3] GET $BaseUrl/api/health"
    Write-Host "  [4] POST $BaseUrl/api/session  (credenciales admin)"
    Write-Host "  [5] GET $BaseUrl/api/database"
    Write-Host "  [6] POST $BaseUrl/api/dataset  (DB $DatabaseId)"
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: DRYRUN completado"
    Write-Host "======================================="
    exit 0
}

$results = [System.Collections.Generic.List[object]]::new()

function Reg {
    param([string]$Num, [string]$Check, [string]$Status, [string]$Detail = "")
    $script:results.Add([PSCustomObject]@{ Num = $Num; Check = $Check; Status = $Status; Detail = $Detail })
}

# [1] Servicio Windows
$svc = Get-Service -Name "Metabase" -ErrorAction SilentlyContinue
if ($svc -and $svc.Status -eq "Running") {
    Reg "1" "Servicio Metabase" "PASS" "Running - StartType: $($svc.StartType)"
} elseif ($svc) {
    Reg "1" "Servicio Metabase" "FAIL" "Estado: $($svc.Status)"
} else {
    Reg "1" "Servicio Metabase" "FAIL" "Servicio no encontrado"
}

# [2] metabase.jar
$jarPath = "$InstallPath\metabase.jar"
if (Test-Path $jarPath) {
    $jar = Get-Item $jarPath
    Reg "2" "metabase.jar" "PASS" "$([math]::Round($jar.Length/1MB,0)) MB en $jarPath"
} else {
    Reg "2" "metabase.jar" "FAIL" "No encontrado en $jarPath"
}

# [3] /api/health
Write-Host "Verificando /api/health..."
try {
    $health = Invoke-RestMethod -Uri "$BaseUrl/api/health" -Method GET -TimeoutSec 10
    Reg "3" "/api/health" "PASS" "HTTP 200 - status: $($health.status)"
} catch {
    Reg "3" "/api/health" "FAIL" $_.Exception.Message
}

# Credenciales para checks 4-6
Write-Host ""
Write-Host "Credenciales admin Metabase (checks 4-6):"
$mbUser    = Read-Host "  >> Usuario (email)"
$mbPassSec = Read-Host "  >> Contrasena" -AsSecureString
$mbPass    = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
                 [Runtime.InteropServices.Marshal]::SecureStringToBSTR($mbPassSec))
Write-Host ""

# [4] Login
Write-Host "Autenticando..."
$token = $null
try {
    $loginBody = ConvertTo-Json @{ username = $mbUser; password = $mbPass }
    $session   = Invoke-RestMethod -Uri "$BaseUrl/api/session" -Method POST -Body $loginBody -ContentType "application/json" -TimeoutSec 10
    $token     = $session.id
    Reg "4" "Login API" "PASS" "HTTP 200 - token obtenido"
} catch {
    Reg "4" "Login API" "FAIL" $_.Exception.Message
}

if ($token) {
    $headers = @{ "X-Metabase-Session" = $token }

    # [5] Bases de datos
    Write-Host "Consultando bases de datos..."
    try {
        $dbResult = Invoke-RestMethod -Uri "$BaseUrl/api/database" -Headers $headers -TimeoutSec 10
        $dbs      = $dbResult.data
        $count    = if ($dbs) { $dbs.Count } else { 0 }
        if ($count -gt 0) {
            $names = ($dbs | ForEach-Object { $_.name }) -join ", "
            Reg "5" "Bases de datos" "PASS" "$count base(s): $names"
        } else {
            Reg "5" "Bases de datos" "OBSERVED" "Sin bases adicionales registradas"
        }
    } catch {
        Reg "5" "Bases de datos" "FAIL" $_.Exception.Message
    }

    # [6] Consulta SQL
    Write-Host "Ejecutando consulta SQL (DB $DatabaseId)..."
    try {
        $qBody = ConvertTo-Json @{
            database = $DatabaseId
            type     = "native"
            native   = @{ query = "SELECT TOP 5 TABLE_NAME, TABLE_TYPE FROM INFORMATION_SCHEMA.TABLES ORDER BY TABLE_NAME" }
        } -Depth 5
        $qResult = Invoke-RestMethod -Uri "$BaseUrl/api/dataset" -Method POST -Headers $headers -Body $qBody -ContentType "application/json" -TimeoutSec 30
        if ($qResult.error) {
            Reg "6" "Consulta SQL (DB $DatabaseId)" "FAIL" $qResult.error
        } else {
            $rowCount = $qResult.data.rows.Count
            Reg "6" "Consulta SQL (DB $DatabaseId)" "PASS" "$rowCount filas devueltas"
        }
    } catch {
        Reg "6" "Consulta SQL (DB $DatabaseId)" "FAIL" $_.Exception.Message
    }

} else {
    Reg "5" "Bases de datos"          "SKIP" "Login fallido - no autenticado"
    Reg "6" "Consulta SQL (DB $DatabaseId)" "SKIP" "Login fallido - no autenticado"
}

# Resumen
$passed   = ($results | Where-Object { $_.Status -eq "PASS"     }).Count
$failed   = ($results | Where-Object { $_.Status -eq "FAIL"     }).Count
$other    = ($results | Where-Object { $_.Status -notin @("PASS","FAIL") }).Count

Write-Host ""
Write-Host "--- RESUMEN ---"
Write-Host ""
foreach ($r in $results) {
    $label = $r.Status.PadRight(8)
    Write-Host "  [$label] [$($r.Num)] $($r.Check.PadRight(28)) $($r.Detail)"
}
Write-Host ""
Write-Host "  PASS : $passed"
Write-Host "  FAIL : $failed"
Write-Host "  OTROS: $other"
Write-Host ""

Write-Host "======================================="
if ($failed -eq 0) {
    Write-Host " RESULTADO FINAL: PASS ($passed/6 checks OK)"
} else {
    Write-Host " RESULTADO FINAL: FAIL ($failed check(s) fallaron)"
}
Write-Host "======================================="

if ($failed -gt 0) {
    Write-Host ""
    Write-Host "Checks fallados:"
    $results | Where-Object { $_.Status -eq "FAIL" } | ForEach-Object {
        Write-Host "  [$($_.Num)] $($_.Check): $($_.Detail)"
    }
}
