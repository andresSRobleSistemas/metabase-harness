param(
    [string]$MetabaseUrl    = "http://localhost:3000",
    [string]$ExportFile     = "",
    [string]$DatabaseName   = "Roble0000 - Reportes",
    [int]$DatabaseId        = 0,
    [string]$CollectionPath = "Norfor/FSC",
    [string]$Username       = "",
    [switch]$DryRun
)

# =======================================================
#  IMPORT DASHBOARDS API (v4) - Metabase Free/OSS
# =======================================================
# Se ejecuta DENTRO de la VM Windows del cliente (Metabase local).
# Compatible Windows PowerShell 5.1 y PowerShell 7.
#
# Importa dashboards desde un JSON con el formato del export validado:
#   { exportedAt, sourceUrl, dashboards: [ { dashboard, cards } ] }
#
# - Solo API REST (compatible OSS). Sin serialization Enterprise.
# - Sin comandos destructivos: no borra ni modifica dashboards, cards
#   ni colecciones existentes. Solo crea contenido nuevo.
# - No toca la base PostgreSQL interna de Metabase.
# - Credenciales: -Username opcional; si falta se pide en runtime.
#   Password SIEMPRE por Read-Host -AsSecureString. Nunca en archivos.
# - Placeholders soportados en el JSON:
#     @@DATABASE_ID@@              -> ID resuelto por -DatabaseName (o -DatabaseId)
#     @@FIELD:<tabla>.<columna>@@  -> resuelto via /api/database/:id/metadata
#     @@COLLECTION_ID@@            -> informativo; manda -CollectionPath
#
# -DryRun: valida TODO (login, base, metadata, vista, placeholders,
#   ruta de coleccion) en modo solo-lectura e informa que haria.
#   No crea coleccion, ni cards, ni dashboard. Obligatorio como
#   primera ejecucion.
#
# Uso tipico (una linea):
#   powershell -ExecutionPolicy Bypass -File .\scripts\import_dashboards_api.ps1 -ExportFile .\clients\norfor\dashboards\fsc_05_romaneos.json -DatabaseName "Roble0000 - Reportes" -CollectionPath "Norfor/FSC" -Username "<admin>" -DryRun

Write-Host "======================================="
Write-Host " IMPORT DASHBOARDS API (v4, Free/OSS)"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host "Modo   : $(if ($DryRun) { 'DRYRUN (solo lectura, no crea nada)' } else { 'EXECUTE (import real)' })"
Write-Host ""

# --- Validaciones de invocacion ---

if ([string]::IsNullOrWhiteSpace($ExportFile) -or -not (Test-Path $ExportFile)) {
    Write-Host "FAIL: -ExportFile no indicado o archivo inexistente: $ExportFile"
    exit 1
}
if ([string]::IsNullOrWhiteSpace($CollectionPath)) {
    Write-Host "FAIL: -CollectionPath vacio. Ejemplo: -CollectionPath 'Norfor/FSC'"
    exit 1
}

# --- Cargar y parsear JSON ---

try {
    $raw  = Get-Content -Path $ExportFile -Raw -Encoding UTF8
    $data = $raw | ConvertFrom-Json
} catch {
    Write-Host "FAIL: el archivo no es JSON valido."
    Write-Host "  $($_.Exception.Message)"
    exit 1
}

if (-not $data.dashboards -or @($data.dashboards).Count -eq 0) {
    Write-Host "FAIL: el JSON no contiene 'dashboards'."
    exit 1
}

# --- Inventario local ---

$fieldPlaceholders = @($raw | Select-String -Pattern '@@FIELD:[^@]+@@' -AllMatches |
    ForEach-Object { $_.Matches } | ForEach-Object { $_.Value } | Sort-Object -Unique)

Write-Host "Archivo    : $ExportFile"
Write-Host "Dashboards : $(@($data.dashboards).Count)"
foreach ($entry in $data.dashboards) {
    $dash  = $entry.dashboard
    $cards = @($entry.cards)
    $dcs   = @($dash.dashcards)
    $virt  = @($dcs | Where-Object { -not $_.card_id })
    Write-Host ""
    Write-Host "  Dashboard '$($dash.name)'"
    Write-Host "    Preguntas (cards)    : $($cards.Count)"
    Write-Host "    Filtros (parameters) : $(@($dash.parameters).Count)"
    Write-Host "    Dashcards            : $($dcs.Count) ($($virt.Count) de texto/heading)"
    $noSchema = @($cards | Where-Object { $_.dataset_query.native.query -notmatch 'reportes\.' })
    if ($noSchema.Count -gt 0) {
        Write-Host "    WARN: $($noSchema.Count) queries sin referencia al schema reportes."
    }
}
Write-Host ""
Write-Host "Placeholders de campo: $($fieldPlaceholders.Count)"
foreach ($ph in $fieldPlaceholders) { Write-Host "    $ph" }
Write-Host ""

# --- Health check ---

Write-Host "Verificando /api/health en $MetabaseUrl..."
try {
    $health = Invoke-RestMethod -Uri "$MetabaseUrl/api/health" -Method GET -TimeoutSec 10
    if ($health.status -ne "ok") { throw "status=$($health.status)" }
    Write-Host "  PASS: ok"
} catch {
    Write-Host "FAIL: Metabase no responde en $MetabaseUrl"
    Write-Host "  $($_.Exception.Message)"
    exit 1
}

# --- Credenciales en runtime ---

if ([string]::IsNullOrWhiteSpace($Username)) {
    $Username = Read-Host "  Usuario admin Metabase (email)"
}
$MbPassSec = Read-Host "  Password admin Metabase" -AsSecureString
$MbPass    = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
                 [Runtime.InteropServices.Marshal]::SecureStringToBSTR($MbPassSec))

Write-Host "Autenticando como $Username..."
$token = $null
try {
    $loginBody = ConvertTo-Json @{ username = $Username; password = $MbPass }
    $session   = Invoke-RestMethod -Uri "$MetabaseUrl/api/session" -Method POST -Body $loginBody -ContentType "application/json" -TimeoutSec 15
    $token     = $session.id
    $MbPass    = $null
    Write-Host "  PASS: token obtenido"
} catch {
    Write-Host "FAIL: Login fallido."
    Write-Host "  $($_.Exception.Message)"
    $MbPass = $null; exit 1
}

$authHdr = @{ "X-Metabase-Session" = $token }

# --- Resolver base de datos (por nombre o por -DatabaseId) ---

Write-Host "Resolviendo base de datos..."
try {
    $dbList    = Invoke-RestMethod -Uri "$MetabaseUrl/api/database" -Headers $authHdr -TimeoutSec 30
    $databases = if ($dbList.data) { $dbList.data } else { $dbList }
} catch {
    Write-Host "FAIL: no se pudo listar las bases: $($_.Exception.Message)"
    exit 1
}

if ($DatabaseId -gt 0) {
    $db = $databases | Where-Object { $_.id -eq $DatabaseId } | Select-Object -First 1
    if (-not $db) {
        Write-Host "FAIL: no existe base con ID $DatabaseId en Metabase."
        exit 1
    }
} else {
    $db = $databases | Where-Object { $_.name -eq $DatabaseName } | Select-Object -First 1
    if (-not $db) {
        Write-Host "FAIL: base '$DatabaseName' no encontrada. Disponibles:"
        $databases | ForEach-Object { Write-Host "  - [$($_.id)] $($_.name)" }
        exit 1
    }
}
$DatabaseId = $db.id
Write-Host "  PASS: '$($db.name)' -> ID $DatabaseId"

# --- Metadata: indice tabla|columna -> field_id ---

Write-Host "Obteniendo metadata de la base $DatabaseId (puede tardar)..."
try {
    $metadata = Invoke-RestMethod -Uri "$MetabaseUrl/api/database/$DatabaseId/metadata" -Headers $authHdr -TimeoutSec 120
} catch {
    Write-Host "FAIL: $($_.Exception.Message)"
    exit 1
}

$fieldIdx  = @{}
$tableIdx  = @{}
foreach ($tabla in $metadata.tables) {
    $tableIdx[$tabla.name.ToLower()] = $tabla
    foreach ($campo in $tabla.fields) {
        $fieldIdx[("$($tabla.name).$($campo.name)").ToLower()] = $campo.id
    }
}
Write-Host "  PASS: $($tableIdx.Count) tablas, $($fieldIdx.Count) campos indexados"

# --- Validar que las vistas referenciadas por placeholders existan ---

Write-Host "Validando vistas referenciadas..."
$viewsNeeded = @($fieldPlaceholders | ForEach-Object {
    if ($_ -match '^@@FIELD:([^.]+)\..+@@$') { $Matches[1] }
} | Sort-Object -Unique)
$viewsMissing = @()
foreach ($v in $viewsNeeded) {
    if ($tableIdx.ContainsKey($v.ToLower())) {
        Write-Host "  PASS: vista '$v' visible en metadata"
    } else {
        Write-Host "  FAIL: vista '$v' NO visible en metadata"
        $viewsMissing += $v
    }
}
if ($viewsMissing.Count -gt 0) {
    Write-Host "FAIL: faltan vistas en la metadata de Metabase."
    Write-Host "  Causa probable: sync de schema pendiente o vista no desplegada en SQL Server."
    Write-Host "  Correr sync de la conexion en Admin > Databases y reintentar."
    exit 1
}

# --- Resolver placeholders (en memoria, antes de crear nada) ---

Write-Host "Resolviendo placeholders de field filters..."
$unresolved = @()
foreach ($entry in $data.dashboards) {
    foreach ($card in @($entry.cards)) {
        $card.dataset_query.database = $DatabaseId
        $tags = $card.dataset_query.native.'template-tags'
        if (-not $tags) { continue }
        foreach ($prop in $tags.PSObject.Properties) {
            $tag = $prop.Value
            if ($tag.type -ne "dimension") { continue }
            $ph = [string]$tag.dimension[1]
            if ($ph -match '^@@FIELD:(.+)@@$') {
                $key = $Matches[1].ToLower()
                if ($fieldIdx.ContainsKey($key)) {
                    $tag.dimension[1] = [int]$fieldIdx[$key]
                } else {
                    $unresolved += "$($card.name) -> $ph"
                }
            } elseif ($ph -match '^@@') {
                $unresolved += "$($card.name) -> $ph (placeholder no reconocido)"
            }
        }
    }
}

if ($unresolved.Count -gt 0) {
    Write-Host "FAIL: $($unresolved.Count) placeholders sin resolver. NO se creo nada."
    foreach ($u in $unresolved) { Write-Host "    $u" }
    exit 1
}
Write-Host "  PASS: todos los placeholders resueltos"

# --- Resolver ruta de coleccion (crea niveles faltantes solo en EXECUTE) ---

Write-Host "Resolviendo ruta de coleccion '$CollectionPath'..."
try {
    $allCols = Invoke-RestMethod -Uri "$MetabaseUrl/api/collection" -Headers $authHdr -TimeoutSec 30
    $allCols = @($allCols | Where-Object { -not $_.archived -and -not $_.personal_owner_id -and $_.id -ne "root" })
} catch {
    Write-Host "FAIL: no se pudo listar colecciones: $($_.Exception.Message)"
    exit 1
}

function Find-ChildCollection($cols, $parentId, $name) {
    $loc = if ($null -eq $parentId) { "/" } else { "/$parentId/" }
    return $cols | Where-Object { $_.name -eq $name -and $_.location -eq $loc } | Select-Object -First 1
}

$segments   = @($CollectionPath -split "/" | Where-Object { $_ -ne "" })
$parentId   = $null
$toCreate   = @()
$pathBroken = $false
foreach ($seg in $segments) {
    if ($pathBroken) { $toCreate += $seg; continue }
    $found = Find-ChildCollection $allCols $parentId $seg
    if ($found) {
        $parentId = $found.id
        Write-Host "  Existe: '$seg' (ID $($found.id))"
    } else {
        $pathBroken = $true
        $toCreate += $seg
    }
}
if ($toCreate.Count -gt 0) {
    Write-Host "  A crear: $($toCreate -join ' / ')"
} else {
    Write-Host "  Ruta completa ya existe (ID final $parentId)"
}

# =======================================================
#  DRYRUN: informar y salir sin crear nada
# =======================================================

if ($DryRun) {
    Write-Host ""
    Write-Host "--- PLAN (que haria con import real) ---"
    if ($toCreate.Count -gt 0) {
        Write-Host "  [1] Crear coleccion(es): $($toCreate -join ' / ') bajo '$CollectionPath'"
    } else {
        Write-Host "  [1] Usar coleccion existente '$CollectionPath' (ID $parentId)"
    }
    foreach ($entry in $data.dashboards) {
        $dash  = $entry.dashboard
        Write-Host "  [2] Crear subcoleccion '$($dash.name)' (si no existe)"
        Write-Host "  [3] Crear $(@($entry.cards).Count) cards (POST /api/card, base ID $DatabaseId)"
        Write-Host "  [4] Crear dashboard '$($dash.name)' con $(@($dash.parameters).Count) filtros"
        Write-Host "  [5] Aplicar $(@($dash.dashcards).Count) dashcards (layout + mappings + texto)"
        Write-Host "  [6] Verificar conteo de dashcards"
    }
    Write-Host ""
    Write-Host "  NO se creo nada (modo solo lectura)."
    Write-Host "  Para el import real: repetir el comando SIN -DryRun (con aprobacion del leader)."
    Write-Host ""
    Write-Host "======================================="
    Write-Host " RESULTADO FINAL: DRYRUN PASS"
    Write-Host "======================================="
    exit 0
}

# =======================================================
#  EXECUTE: confirmacion e import real
# =======================================================

Write-Host ""
Write-Host "ATENCION: se va a crear contenido nuevo en $MetabaseUrl (no se borra nada)."
$confirm = Read-Host "  Escribir IMPORTAR para continuar"
if ($confirm -ne "IMPORTAR") {
    Write-Host "Cancelado por el usuario. No se creo nada."
    exit 1
}

# Crear niveles de coleccion faltantes
foreach ($seg in $toCreate) {
    try {
        $colBody = ConvertTo-Json @{ name = $seg; parent_id = $parentId }
        $newCol  = Invoke-RestMethod -Uri "$MetabaseUrl/api/collection" -Method POST -Headers $authHdr -Body $colBody -ContentType "application/json" -TimeoutSec 30
        $parentId = $newCol.id
        Write-Host "  PASS: coleccion '$seg' creada (ID $parentId)"
    } catch {
        Write-Host "FAIL: no se pudo crear la coleccion '$seg': $($_.Exception.Message)"
        exit 1
    }
}
$baseCollectionId = $parentId

$stats = @{ cards_ok = 0; cards_error = 0; dashboards_ok = 0; dashboards_error = 0; dashcards_skip = 0 }

foreach ($entry in $data.dashboards) {
    $dash  = $entry.dashboard
    $cards = @($entry.cards)
    Write-Host ""
    Write-Host "-- Dashboard '$($dash.name)' --"

    # 1. Subcoleccion del dashboard (reusar si existe)
    $dashCol = Find-ChildCollection $allCols $baseCollectionId $dash.name
    if ($dashCol) {
        Write-Host "  Subcoleccion existente '$($dash.name)' (ID $($dashCol.id)) - se reusa"
        $dashColId = $dashCol.id
    } else {
        try {
            $colBody = ConvertTo-Json @{ name = $dash.name; parent_id = $baseCollectionId }
            $newCol  = Invoke-RestMethod -Uri "$MetabaseUrl/api/collection" -Method POST -Headers $authHdr -Body $colBody -ContentType "application/json" -TimeoutSec 30
            $dashColId = $newCol.id
            Write-Host "  PASS: subcoleccion creada (ID $dashColId)"
        } catch {
            Write-Host "  FAIL: no se pudo crear la subcoleccion: $($_.Exception.Message)"
            $stats.dashboards_error++
            continue
        }
    }

    # 2. Cards
    $cardIdMap = @{}
    foreach ($card in $cards) {
        try {
            $cardPayload = @{
                name                   = $card.name
                display                = $card.display
                visualization_settings = $card.visualization_settings
                dataset_query          = $card.dataset_query
                description            = $card.description
                collection_id          = $dashColId
            }
            $body    = ConvertTo-Json $cardPayload -Depth 30
            $newCard = Invoke-RestMethod -Uri "$MetabaseUrl/api/card" -Method POST -Headers $authHdr -Body $body -ContentType "application/json" -TimeoutSec 60
            $cardIdMap[[string]$card.id] = $newCard.id
            Write-Host "  OK card '$($card.name)' ($($card.id) -> $($newCard.id))"
            $stats.cards_ok++
        } catch {
            Write-Host "  ERROR card '$($card.name)': $($_.Exception.Message)"
            $stats.cards_error++
        }
    }

    # 3. Dashboard
    try {
        $dashBody = ConvertTo-Json @{
            name          = $dash.name
            description   = $dash.description
            collection_id = $dashColId
            parameters    = $dash.parameters
        } -Depth 30
        $newDash = Invoke-RestMethod -Uri "$MetabaseUrl/api/dashboard" -Method POST -Headers $authHdr -Body $dashBody -ContentType "application/json" -TimeoutSec 30
        Write-Host "  PASS: dashboard creado (ID $($newDash.id))"
    } catch {
        Write-Host "  FAIL: no se pudo crear el dashboard: $($_.Exception.Message)"
        $stats.dashboards_error++
        continue
    }

    # 4. Dashcards (incluye virtuales texto/heading)
    $newDashcards = @()
    $idx = 0
    foreach ($dcOld in @($dash.dashcards)) {
        $idx++
        if (-not $dcOld.card_id) {
            $newDashcards += @{
                id                     = -1 * $idx
                card_id                = $null
                row                    = $dcOld.row
                col                    = $dcOld.col
                size_x                 = $dcOld.size_x
                size_y                 = $dcOld.size_y
                visualization_settings = $dcOld.visualization_settings
                parameter_mappings     = @()
            }
            continue
        }
        if (-not $cardIdMap.ContainsKey([string]$dcOld.card_id)) {
            Write-Host "  WARN: dashcard salteado (card $($dcOld.card_id) no fue creada)"
            $stats.dashcards_skip++
            continue
        }
        $newPms = @()
        foreach ($pm in @($dcOld.parameter_mappings)) {
            $newPms += @{
                parameter_id = $pm.parameter_id
                card_id      = $cardIdMap[[string]$pm.card_id]
                target       = $pm.target
            }
        }
        $newDashcards += @{
            id                     = -1 * $idx
            card_id                = $cardIdMap[[string]$dcOld.card_id]
            row                    = $dcOld.row
            col                    = $dcOld.col
            size_x                 = $dcOld.size_x
            size_y                 = $dcOld.size_y
            visualization_settings = $dcOld.visualization_settings
            parameter_mappings     = $newPms
        }
    }

    $placed = $false
    try {
        $cardsBody = ConvertTo-Json @{ cards = $newDashcards } -Depth 30
        Invoke-RestMethod -Uri "$MetabaseUrl/api/dashboard/$($newDash.id)/cards" -Method PUT -Headers $authHdr -Body $cardsBody -ContentType "application/json" -TimeoutSec 60 | Out-Null
        $placed = $true
        Write-Host "  PASS: layout aplicado via PUT /dashboard/:id/cards"
    } catch {
        Write-Host "  WARN: PUT /dashboard/:id/cards fallo, probando PUT /dashboard/:id con dashcards..."
        try {
            $dcBody = ConvertTo-Json @{ dashcards = $newDashcards } -Depth 30
            Invoke-RestMethod -Uri "$MetabaseUrl/api/dashboard/$($newDash.id)" -Method PUT -Headers $authHdr -Body $dcBody -ContentType "application/json" -TimeoutSec 60 | Out-Null
            $placed = $true
            Write-Host "  PASS: layout aplicado via PUT /dashboard/:id (dashcards)"
        } catch {
            Write-Host "  FAIL: no se pudo aplicar el layout: $($_.Exception.Message)"
        }
    }

    # 5. Verificacion
    if ($placed) {
        try {
            $check    = Invoke-RestMethod -Uri "$MetabaseUrl/api/dashboard/$($newDash.id)" -Headers $authHdr -TimeoutSec 30
            $expected = $newDashcards.Count
            $got      = @($check.dashcards).Count
            if ($got -eq $expected) {
                Write-Host "  PASS: verificacion dashcards $got/$expected"
                $stats.dashboards_ok++
            } else {
                Write-Host "  WARN: verificacion dashcards $got/$expected"
                $stats.dashboards_error++
            }
            Write-Host "  URL: $MetabaseUrl/dashboard/$($newDash.id)"
        } catch {
            Write-Host "  WARN: no se pudo verificar el dashboard: $($_.Exception.Message)"
            $stats.dashboards_error++
        }
    } else {
        $stats.dashboards_error++
    }
}

# --- Resumen ---

Write-Host ""
Write-Host "--- RESUMEN ---"
Write-Host "  Cards      : OK=$($stats.cards_ok)  ERROR=$($stats.cards_error)"
Write-Host "  Dashboards : OK=$($stats.dashboards_ok)  ERROR=$($stats.dashboards_error)"
Write-Host "  Dashcards salteados: $($stats.dashcards_skip)"
Write-Host ""
Write-Host "======================================="
if ($stats.cards_error -eq 0 -and $stats.dashboards_error -eq 0) {
    Write-Host " RESULTADO FINAL: PASS"
} else {
    Write-Host " RESULTADO FINAL: FAIL"
}
Write-Host "======================================="
Write-Host ""
Write-Host "Siguiente paso: completar VALIDACION_POST_IMPORT_ROMANEOS.md"
Write-Host "y registrar evidencia en progress/current.md."

if ($stats.cards_error -gt 0 -or $stats.dashboards_error -gt 0) { exit 1 }
