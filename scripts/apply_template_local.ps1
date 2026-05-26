param(
    [string]$BaseUrl   = "http://localhost:3000",
    [string]$DbName    = "",
    [string]$SourceDir = "C:\repos\metabase-template\source",
    [switch]$DryRun
)

$semanticTypeMap = @{
    "PK"                = "type/PK"
    "FK"                = "type/FK"
    "Name"              = "type/Name"
    "Title"             = "type/Title"
    "Description"       = "type/Description"
    "Currency"          = "type/Currency"
    "Quantity"          = "type/Quantity"
    "Percentage"        = "type/Percentage"
    "Category"          = "type/Category"
    "CreationDate"      = "type/CreationDate"
    "CreationTimestamp" = "type/CreationTimestamp"
    "Email"             = "type/Email"
    "URL"               = "type/URL"
    "City"              = "type/City"
    "State"             = "type/State"
    "Country"           = "type/Country"
}

Write-Host "======================================="
Write-Host " APPLY TEMPLATE LOCAL (API localhost)"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se aplica ninguna configuracion."
    Write-Host ""
    Write-Host "--- PLAN DE EJECUCION ---"
    Write-Host "  [1] Verificar 4 CSVs en        : $SourceDir"
    Write-Host "  [2] GET $BaseUrl/api/health"
    Write-Host "  [3] POST $BaseUrl/api/session  (credenciales admin)"
    Write-Host "  [4] Buscar base de datos        : $(if ($DbName) { $DbName } else { '<se solicitara>' })"
    Write-Host "  [5] GET /api/database/:id/metadata"
    Write-Host "  [6] Aplicar tablas.csv          (PUT /api/table/:id)"
    Write-Host "  [7] Aplicar campos.csv          (PUT /api/field/:id)"
    Write-Host "  [8] Aplicar relaciones.csv      (PUT /api/field/:id FK)"
    Write-Host "  [9] Aplicar remappings.csv      (POST /api/field/:id/dimension+values)"
    Write-Host ""
    Write-Host "  Prerequisito: git pull en C:\repos\metabase-template"
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: DRYRUN completado"
    Write-Host "======================================="
    exit 0
}

# Verificar CSVs
foreach ($csv in @("tablas.csv","campos.csv","relaciones.csv","remappings.csv")) {
    if (-not (Test-Path "$SourceDir\$csv")) {
        Write-Host "FAIL: $SourceDir\$csv no encontrado."
        Write-Host "  Hacer git pull en C:\repos\metabase-template"
        exit 1
    }
}
Write-Host "PASS: 4 CSVs encontrados en $SourceDir"

# Recolectar parametros
if ([string]::IsNullOrWhiteSpace($DbName)) {
    $DbName = Read-Host "  Nombre de la base en Metabase (ej: Roble0003 - Reportes)"
    if ([string]::IsNullOrWhiteSpace($DbName)) { Write-Host "ERROR: -DbName requerido."; exit 1 }
}

$MbUser    = Read-Host "  Usuario admin Metabase (email)"
$MbPassSec = Read-Host "  Password admin Metabase" -AsSecureString
$MbPass    = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
                 [Runtime.InteropServices.Marshal]::SecureStringToBSTR($MbPassSec))

Write-Host ""
Write-Host "  BaseUrl : $BaseUrl"
Write-Host "  DbName  : $DbName"
Write-Host "  User    : $MbUser"
Write-Host ""

# Health check
Write-Host "Verificando /api/health..."
try {
    $health = Invoke-RestMethod -Uri "$BaseUrl/api/health" -Method GET -TimeoutSec 10
    if ($health.status -ne "ok") { throw "status=$($health.status)" }
    Write-Host "  PASS: ok"
} catch {
    Write-Host "FAIL: Metabase no responde en $BaseUrl"
    Write-Host "  $($_.Exception.Message)"
    $MbPass = $null; exit 1
}

# Login
Write-Host "Autenticando..."
$token = $null
try {
    $loginBody = ConvertTo-Json @{ username = $MbUser; password = $MbPass }
    $session   = Invoke-RestMethod -Uri "$BaseUrl/api/session" -Method POST -Body $loginBody -ContentType "application/json" -TimeoutSec 15
    $token     = $session.id
    $MbPass    = $null
    Write-Host "  PASS: token obtenido"
} catch {
    Write-Host "FAIL: Login fallido."
    Write-Host "  $($_.Exception.Message)"
    $MbPass = $null; exit 1
}

$authHdr = @{ "X-Metabase-Session" = $token }

# Buscar base de datos
Write-Host "Buscando base '$DbName'..."
try {
    $dbList    = Invoke-RestMethod -Uri "$BaseUrl/api/database" -Headers $authHdr -TimeoutSec 30
    $databases = if ($dbList.data) { $dbList.data } else { $dbList }
    $db        = $databases | Where-Object { $_.name -eq $DbName } | Select-Object -First 1
    if (-not $db) {
        Write-Host "FAIL: Base '$DbName' no encontrada. Disponibles:"
        $databases | ForEach-Object { Write-Host "  - $($_.name)" }
        exit 1
    }
    $dbId = $db.id
    Write-Host "  PASS: ID = $dbId"
} catch {
    Write-Host "FAIL: $($_.Exception.Message)"; exit 1
}

# Obtener metadata
Write-Host "Obteniendo metadata (puede tardar)..."
try {
    $metadata = Invoke-RestMethod -Uri "$BaseUrl/api/database/$dbId/metadata" -Headers $authHdr -TimeoutSec 120
} catch {
    Write-Host "FAIL: $($_.Exception.Message)"; exit 1
}

# Construir indices por nombre
$tablasIdx = @{}
$camposIdx = @{}
foreach ($tabla in $metadata.tables) {
    $tablasIdx[$tabla.name] = $tabla
    foreach ($campo in $tabla.fields) {
        $camposIdx["$($tabla.name)|$($campo.name)"] = $campo
    }
}
Write-Host "  PASS: $($tablasIdx.Count) tablas, $($camposIdx.Count) campos indexados"

$stats = @{
    tablas_ok=0; tablas_warn=0; tablas_error=0
    campos_ok=0; campos_warn=0; campos_error=0
    relaciones_ok=0; relaciones_warn=0; relaciones_error=0
    remappings_ok=0; remappings_warn=0; remappings_error=0
}

# --- tablas.csv ---
Write-Host ""
Write-Host "Procesando tablas.csv..."
$tablasCsv = Import-Csv "$SourceDir\tablas.csv" -Encoding UTF8
foreach ($row in $tablasCsv) {
    if (-not $tablasIdx.ContainsKey($row.tabla_db)) {
        Write-Host "  [WARN] Tabla '$($row.tabla_db)' no existe en Metabase"
        $stats.tablas_warn++; continue
    }
    try {
        $tid  = $tablasIdx[$row.tabla_db].id
        $vis  = if ($row.visible -ieq "false") { "hidden" } else { $null }
        $body = ConvertTo-Json @{ display_name=$row.display_name; description=$row.descripcion; visibility_type=$vis }
        Invoke-RestMethod -Uri "$BaseUrl/api/table/$tid" -Method PUT -Headers $authHdr -Body $body -ContentType "application/json" -TimeoutSec 30 | Out-Null
        $stats.tablas_ok++
    } catch {
        Write-Host "  [ERROR] Tabla '$($row.tabla_db)': $($_.Exception.Message)"
        $stats.tablas_error++
    }
}
Write-Host "  OK=$($stats.tablas_ok)  WARN=$($stats.tablas_warn)  ERROR=$($stats.tablas_error)"

# --- campos.csv ---
Write-Host ""
Write-Host "Procesando campos.csv..."
$camposCsv = Import-Csv "$SourceDir\campos.csv" -Encoding UTF8
foreach ($row in $camposCsv) {
    $key = "$($row.tabla_db)|$($row.campo_db)"
    if (-not $camposIdx.ContainsKey($key)) {
        Write-Host "  [WARN] Campo '$($row.tabla_db).$($row.campo_db)' no existe en Metabase"
        $stats.campos_warn++; continue
    }
    try {
        $fid     = $camposIdx[$key].id
        $semType = if ($semanticTypeMap.ContainsKey($row.tipo_semantico)) { $semanticTypeMap[$row.tipo_semantico] } else { $null }
        $body    = ConvertTo-Json @{ display_name=$row.display_name; description=$row.descripcion; semantic_type=$semType }
        Invoke-RestMethod -Uri "$BaseUrl/api/field/$fid" -Method PUT -Headers $authHdr -Body $body -ContentType "application/json" -TimeoutSec 30 | Out-Null
        $stats.campos_ok++
    } catch {
        Write-Host "  [ERROR] Campo '$key': $($_.Exception.Message)"
        $stats.campos_error++
    }
}
Write-Host "  OK=$($stats.campos_ok)  WARN=$($stats.campos_warn)  ERROR=$($stats.campos_error)"

# --- relaciones.csv ---
Write-Host ""
Write-Host "Procesando relaciones.csv..."
$relacionesCsv = Import-Csv "$SourceDir\relaciones.csv" -Encoding UTF8
foreach ($row in $relacionesCsv) {
    $origen  = "$($row.tabla_origen)|$($row.campo_origen)"
    $destino = "$($row.tabla_destino)|$($row.campo_destino)"
    if (-not $camposIdx.ContainsKey($origen) -or -not $camposIdx.ContainsKey($destino)) {
        Write-Host "  [WARN] Relacion $origen -> $destino: campo no encontrado"
        $stats.relaciones_warn++; continue
    }
    try {
        $fid  = $camposIdx[$origen].id
        $tfid = $camposIdx[$destino].id
        $body = ConvertTo-Json @{ semantic_type="type/FK"; fk_target_field_id=$tfid }
        Invoke-RestMethod -Uri "$BaseUrl/api/field/$fid" -Method PUT -Headers $authHdr -Body $body -ContentType "application/json" -TimeoutSec 30 | Out-Null
        $stats.relaciones_ok++
    } catch {
        Write-Host "  [ERROR] Relacion $origen -> $destino: $($_.Exception.Message)"
        $stats.relaciones_error++
    }
}
Write-Host "  OK=$($stats.relaciones_ok)  WARN=$($stats.relaciones_warn)  ERROR=$($stats.relaciones_error)"

# --- remappings.csv ---
Write-Host ""
Write-Host "Procesando remappings.csv..."
$remappingsCsv = Import-Csv "$SourceDir\remappings.csv" -Encoding UTF8
$remappingGroups = @{}
foreach ($row in $remappingsCsv) {
    $key = "$($row.tabla_db)|$($row.campo_db)"
    if (-not $remappingGroups.ContainsKey($key)) { $remappingGroups[$key] = @{} }
    $remappingGroups[$key][$row.valor_crudo] = $row.valor_legible
}
foreach ($key in $remappingGroups.Keys) {
    if (-not $camposIdx.ContainsKey($key)) {
        Write-Host "  [WARN] Remapping para '$key' no encontrado en Metabase"
        $stats.remappings_warn++; continue
    }
    try {
        $fid     = $camposIdx[$key].id
        $dimBody = ConvertTo-Json @{ name="Display values"; type="internal"; human_readable_field_id=$null }
        Invoke-RestMethod -Uri "$BaseUrl/api/field/$fid/dimension" -Method POST -Headers $authHdr -Body $dimBody -ContentType "application/json" -TimeoutSec 30 | Out-Null
        $vals = @()
        foreach ($k in $remappingGroups[$key].Keys) { $vals += ,@($k, $remappingGroups[$key][$k]) }
        $valBody = ConvertTo-Json @{ values=$vals } -Depth 5
        Invoke-RestMethod -Uri "$BaseUrl/api/field/$fid/values" -Method POST -Headers $authHdr -Body $valBody -ContentType "application/json" -TimeoutSec 30 | Out-Null
        $stats.remappings_ok++
    } catch {
        Write-Host "  [ERROR] Remapping '$key': $($_.Exception.Message)"
        $stats.remappings_error++
    }
}
Write-Host "  OK=$($stats.remappings_ok)  WARN=$($stats.remappings_warn)  ERROR=$($stats.remappings_error)"

# Resumen
$errores = $stats.tablas_error + $stats.campos_error + $stats.relaciones_error + $stats.remappings_error

Write-Host ""
Write-Host "--- RESUMEN ---"
Write-Host "  Tablas     : OK=$($stats.tablas_ok)  WARN=$($stats.tablas_warn)  ERROR=$($stats.tablas_error)"
Write-Host "  Campos     : OK=$($stats.campos_ok)  WARN=$($stats.campos_warn)  ERROR=$($stats.campos_error)"
Write-Host "  Relaciones : OK=$($stats.relaciones_ok)  WARN=$($stats.relaciones_warn)  ERROR=$($stats.relaciones_error)"
Write-Host "  Remappings : OK=$($stats.remappings_ok)  WARN=$($stats.remappings_warn)  ERROR=$($stats.remappings_error)"
Write-Host ""
Write-Host "======================================="
if ($errores -eq 0) {
    Write-Host " RESULTADO FINAL: PASS"
} else {
    Write-Host " RESULTADO FINAL: FAIL ($errores errores)"
}
Write-Host "======================================="

if ($errores -gt 0) {
    Write-Host ""
    Write-Host "Revisar errores arriba."
    exit 1
}

Write-Host ""
Write-Host "Template aplicado correctamente en $BaseUrl"
Write-Host ""
Write-Host "Validar visualmente en Metabase:"
Write-Host "  - Tablas con display_name correcto"
Write-Host "  - Campos con descripcion y tipo semantico"
Write-Host "  - Remappings activos en campos categoricos"
Write-Host ""
Write-Host "Registrar evidencia en progress/current.md."
