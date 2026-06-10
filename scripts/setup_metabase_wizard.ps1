param(
    [string]$BaseUrl   = "http://localhost:3000",
    [string]$FirstName = "",
    [string]$LastName  = "",
    [string]$Email     = "",
    [string]$SiteName  = "",
    [switch]$DryRun
)

Write-Host "======================================="
Write-Host " SETUP WIZARD METABASE (Fase 8)"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se ejecuta el wizard."
    Write-Host ""
    Write-Host "--- PLAN DE EJECUCION ---"
    Write-Host "  [1] GET  $BaseUrl/api/health"
    Write-Host "  [2] GET  $BaseUrl/api/session/properties   (setup-token)"
    Write-Host "       Si setup-token ausente: PASS sin hacer nada (ya configurado)"
    Write-Host "  [3] POST $BaseUrl/api/setup                (crear usuario admin)"
    Write-Host "  [4] POST $BaseUrl/api/session              (verificar login)"
    Write-Host ""
    Write-Host "  Parametros:"
    Write-Host "  FirstName : $(if ($FirstName) { $FirstName } else { '<se solicitara>' })"
    Write-Host "  LastName  : $(if ($LastName)  { $LastName  } else { '<se solicitara>' })"
    Write-Host "  Email     : $(if ($Email)     { $Email     } else { '<se solicitara>' })"
    Write-Host "  SiteName  : $(if ($SiteName)  { $SiteName  } else { '<se solicitara>' })"
    Write-Host "  Password  : <se solicitara>"
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: DRYRUN completado"
    Write-Host "======================================="
    exit 0
}

# Health check
Write-Host "Verificando /api/health..."
try {
    $health = Invoke-RestMethod -Uri "$BaseUrl/api/health" -Method GET -TimeoutSec 10
    if ($health.status -ne "ok") { throw "status=$($health.status)" }
    Write-Host "  PASS: ok"
} catch {
    Write-Host "FAIL: Metabase no responde en $BaseUrl"
    Write-Host "  $($_.Exception.Message)"
    exit 1
}

# Verificar si ya esta configurado
Write-Host "Verificando estado del setup..."
try {
    $props      = Invoke-RestMethod -Uri "$BaseUrl/api/session/properties" -Method GET -TimeoutSec 10
    $setupToken = $props."setup-token"
} catch {
    Write-Host "FAIL: No se pudo obtener /api/session/properties."
    Write-Host "  $($_.Exception.Message)"
    exit 1
}

$hasUserSetup = $props."has-user-setup"
if ((-not $setupToken) -or ($hasUserSetup -eq $true)) {
    Write-Host "  INFO: Metabase ya fue configurado (has-user-setup=$hasUserSetup)."
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: PASS (ya configurado)"
    Write-Host "======================================="
    Write-Host ""
    Write-Host "  Usar las credenciales existentes para connect_metabase_sqlserver.ps1"
    exit 0
}

Write-Host "  INFO: setup-token presente. Wizard pendiente."
Write-Host ""

# Recolectar parametros
Write-Host "Datos del usuario admin:"
if ([string]::IsNullOrWhiteSpace($FirstName)) { $FirstName = Read-Host "  Nombre (First name)" }
if ([string]::IsNullOrWhiteSpace($LastName))  { $LastName  = Read-Host "  Apellido (Last name)" }
if ([string]::IsNullOrWhiteSpace($Email))     { $Email     = Read-Host "  Email admin" }
if ([string]::IsNullOrWhiteSpace($SiteName))  { $SiteName  = Read-Host "  Nombre de la empresa/instancia" }

$passSec = Read-Host "  Password admin" -AsSecureString
$pass    = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
               [Runtime.InteropServices.Marshal]::SecureStringToBSTR($passSec))

Write-Host ""
Write-Host "  BaseUrl  : $BaseUrl"
Write-Host "  Email    : $Email"
Write-Host "  SiteName : $SiteName"
Write-Host ""

# Ejecutar setup
Write-Host "Ejecutando wizard via API..."
try {
    $setupBody = ConvertTo-Json @{
        token    = $setupToken
        user     = @{
            first_name = $FirstName
            last_name  = $LastName
            email      = $Email
            password   = $pass
            site_name  = $SiteName
        }
        prefs    = @{
            site_name      = $SiteName
            site_locale    = "en"
            allow_tracking = $false
        }
        database = $null
    } -Depth 5

    Invoke-RestMethod -Uri "$BaseUrl/api/setup" -Method POST -Body $setupBody -ContentType "application/json" -TimeoutSec 30 | Out-Null
    $pass = $null
    Write-Host "  PASS: Setup completado."
} catch {
    $pass = $null
    Write-Host "FAIL: Error al ejecutar el wizard."
    Write-Host "  $($_.Exception.Message)"
    exit 1
}

# Verificar login
Write-Host ""
Write-Host "Verificando login con las nuevas credenciales..."
$passVerif = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
                 [Runtime.InteropServices.Marshal]::SecureStringToBSTR($passSec))
try {
    $loginBody = ConvertTo-Json @{ username = $Email; password = $passVerif }
    $session   = Invoke-RestMethod -Uri "$BaseUrl/api/session" -Method POST -Body $loginBody -ContentType "application/json" -TimeoutSec 15
    $passVerif = $null
    if ($session.id) {
        Write-Host "  PASS: Login exitoso."
    } else {
        throw "Token ausente en respuesta"
    }
} catch {
    $passVerif = $null
    Write-Host "  WARN: Setup OK pero verificacion de login fallo."
    Write-Host "  $($_.Exception.Message)"
    Write-Host "  Verificar manualmente en $BaseUrl"
}

Write-Host ""
Write-Host "======================================="
Write-Host " RESULTADO FINAL: PASS"
Write-Host "======================================="
Write-Host ""
Write-Host "Wizard completado. Usuario admin creado:"
Write-Host "  Email    : $Email"
Write-Host "  SiteName : $SiteName"
Write-Host "  URL      : $BaseUrl"
Write-Host ""
Write-Host "Proximos pasos:"
Write-Host "  Fase 10: powershell -ExecutionPolicy Bypass -File C:\metabase\scripts\connect_metabase_sqlserver.ps1"
Write-Host "  Fase 12: powershell -ExecutionPolicy Bypass -File C:\metabase\scripts\run_smoke_tests.ps1"
