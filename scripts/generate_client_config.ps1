param(
    [string]$ConfigFile = "C:\metabase\config\client-config.json",
    [switch]$DryRun
)

function Ask {
    param([string]$Label, [string]$Default = "")
    if ($Default) {
        $val = Read-Host "  $Label [$Default]"
        if ([string]::IsNullOrWhiteSpace($val)) { return $Default } else { return $val }
    } else {
        return Read-Host "  $Label"
    }
}

Write-Host "======================================="
Write-Host " GENERAR CONFIG DE CLIENTE"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host ""
Write-Host "Completar cada campo. Enter acepta el valor entre [corchetes]."
Write-Host "Las passwords NO se guardan en este archivo."
Write-Host ""

# --- 1. Identificacion ---
Write-Host "-- 1. Identificacion del cliente --"
$clienteCorto    = Ask "Nombre corto (sin espacios, minusculas)" "cliente"
$clienteCompleto = Ask "Nombre completo del cliente"
$tecnico         = Ask "Tecnico responsable" $env:USERNAME
$mbVersion       = Ask "Version Metabase" "0.59.6.3"
Write-Host ""

# --- 2. VM ---
Write-Host "-- 2. VM Windows --"
$vmHostname  = Ask "Hostname VM" "server-erp-$clienteCorto"
$vmAdminUser = Ask "Usuario admin local VM" "Administrador"
Write-Host ""

# --- 3. SQL Server ---
Write-Host "-- 3. SQL Server del cliente --"
$sqlHost   = Ask "Host SQL Server" "sql.internal.roble"
$sqlPuerto = Ask "Puerto SQL Server" "1433"
$sqlBase   = Ask "Nombre base RobleERP" "Roble0000"
$sqlSchema = Ask "Schema de vistas de reportes" "reportes"
$sqlUser   = Ask "Usuario SQL Server (reportes)" "INFORMES"
Write-Host ""

# --- 4. Metabase ---
Write-Host "-- 4. Metabase --"
$mbPuerto    = Ask "Puerto Metabase" "3000"
$mbUrlDef    = "http://$vmHostname`:$mbPuerto"
$mbUrl       = Ask "URL interna" $mbUrlDef
$mbEmail     = Ask "Email admin Metabase" "admin.roble@$clienteCorto.com.ar"
$mbFirstName = Ask "Nombre admin Metabase" "Admin"
$mbLastName  = Ask "Apellido admin Metabase" "Roble"
$mbSiteName  = Ask "Nombre de la instancia (site name)" $clienteCompleto
$mbConnName  = Ask "Nombre conexion SQL Server en Metabase" "$sqlBase - Reportes"
Write-Host ""

# --- 5. PostgreSQL ---
Write-Host "-- 5. PostgreSQL interno --"
$pgPuerto = Ask "Puerto PostgreSQL" "5432"
$pgBase   = Ask "Base de datos interna Metabase" "metabase_internal"
$pgUser   = Ask "Usuario PostgreSQL para Metabase" "metabase_app"
Write-Host ""

# Construir config
$config = [ordered]@{
    "_version"   = "1.0"
    "_tecnico"   = $tecnico
    "_fecha"     = (Get-Date -Format "yyyy-MM-dd")
    "cliente"    = [ordered]@{
        "nombre_corto"    = $clienteCorto
        "nombre_completo" = $clienteCompleto
        "mb_version"      = $mbVersion
    }
    "vm"         = [ordered]@{
        "hostname"   = $vmHostname
        "admin_user" = $vmAdminUser
    }
    "sql_server" = [ordered]@{
        "host"     = $sqlHost
        "puerto"   = [int]$sqlPuerto
        "base_erp" = $sqlBase
        "schema"   = $sqlSchema
        "usuario"  = $sqlUser
    }
    "metabase"   = [ordered]@{
        "url"             = $mbUrl
        "puerto"          = [int]$mbPuerto
        "admin_email"     = $mbEmail
        "admin_firstname" = $mbFirstName
        "admin_lastname"  = $mbLastName
        "site_name"       = $mbSiteName
        "connection_name" = $mbConnName
    }
    "postgres"   = [ordered]@{
        "puerto"  = [int]$pgPuerto
        "base"    = $pgBase
        "usuario" = $pgUser
    }
}

$json = ConvertTo-Json $config -Depth 5

Write-Host ""
Write-Host "--- CONFIGURACION GENERADA ---"
Write-Host $json
Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se guarda el archivo."
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: DRYRUN completado"
    Write-Host "======================================="
    exit 0
}

# Guardar
$configDir = Split-Path $ConfigFile -Parent
if (-not (Test-Path $configDir)) {
    New-Item -ItemType Directory -Path $configDir -Force | Out-Null
    Write-Host "INFO: Creada carpeta $configDir"
}

$json | Out-File -FilePath $ConfigFile -Encoding UTF8 -Force
Write-Host "PASS: Config guardada en $ConfigFile"
Write-Host ""
Write-Host "======================================="
Write-Host " RESULTADO FINAL: PASS"
Write-Host "======================================="
Write-Host ""
Write-Host "AVISO: este archivo no contiene passwords."
Write-Host "  Guardar passwords en el password manager."
Write-Host ""
Write-Host "Proximos pasos:"
Write-Host "  Copiar $ConfigFile a la VM del cliente en la misma ruta"
Write-Host "  Ejecutar: bootstrap.ps1 -ConfigFile C:\metabase\config\client-config.json"
