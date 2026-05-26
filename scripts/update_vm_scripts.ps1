param(
    [string]$SourcePath = "",
    [string]$DestPath   = "C:\metabase\scripts",
    [switch]$DryRun
)

Write-Host "======================================="
Write-Host " ACTUALIZAR SCRIPTS METABASE EN VM"
Write-Host "======================================="
Write-Host "Fecha  : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "Equipo : $env:COMPUTERNAME"
Write-Host ""

if ($DryRun) {
    Write-Host "MODO DRYRUN: no se copiara ningun archivo."
    Write-Host ""
}

# Origen
if ([string]::IsNullOrWhiteSpace($SourcePath)) {
    $SourcePath = Read-Host "  Ruta origen de scripts (ej: C:\Users\administrador\Desktop\scripts)"
}
if ([string]::IsNullOrWhiteSpace($SourcePath)) {
    Write-Host "ERROR: Debe indicar la ruta de origen."
    exit 1
}
if (-not (Test-Path $SourcePath)) {
    Write-Host "ERROR: La ruta origen no existe: $SourcePath"
    exit 1
}

Write-Host "  Origen  : $SourcePath"
Write-Host "  Destino : $DestPath"
Write-Host ""

# Crear destino si no existe
if (-not (Test-Path $DestPath)) {
    if ($DryRun) {
        Write-Host "DRYRUN: Crearia carpeta destino: $DestPath"
    } else {
        New-Item -ItemType Directory -Force -Path $DestPath | Out-Null
        Write-Host "INFO: Carpeta creada: $DestPath"
    }
}

# Recolectar scripts a copiar
$scripts = Get-ChildItem -Path $SourcePath -Filter "*.ps1" -File
if ($scripts.Count -eq 0) {
    Write-Host "OBSERVED: No se encontraron archivos .ps1 en $SourcePath"
    exit 0
}

Write-Host "--- SCRIPTS ENCONTRADOS EN ORIGEN: $($scripts.Count) ---"
Write-Host ""

$copied  = 0
$skipped = 0
$new     = 0

foreach ($src in $scripts) {
    $destFile = Join-Path $DestPath $src.Name

    if (-not (Test-Path $destFile)) {
        $status = "NUEVO"
        $action = $true
    } else {
        $destInfo = Get-Item $destFile
        if ($src.LastWriteTime -gt $destInfo.LastWriteTime) {
            $status = "ACTUALIZAR"
            $action = $true
        } else {
            $status = "OK"
            $action = $false
        }
    }

    if ($action) {
        if ($DryRun) {
            Write-Host "  DRYRUN [$status] $($src.Name)"
        } else {
            Copy-Item -Path $src.FullName -Destination $destFile -Force
            Write-Host "  PASS   [$status] $($src.Name)"
        }
        if ($status -eq "NUEVO") { $new++ } else { $copied++ }
    } else {
        Write-Host "  SKIP   [$status] $($src.Name)"
        $skipped++
    }
}

Write-Host ""
Write-Host "--- RESUMEN ---"
if ($DryRun) {
    Write-Host "  Nuevos a copiar    : $new"
    Write-Host "  A actualizar       : $copied"
    Write-Host "  Ya actualizados    : $skipped"
} else {
    Write-Host "  Nuevos copiados    : $new"
    Write-Host "  Actualizados       : $copied"
    Write-Host "  Sin cambios        : $skipped"
}
Write-Host ""

Write-Host "======================================="
if ($DryRun) {
    Write-Host " RESULTADO FINAL: DRYRUN completado"
} else {
    Write-Host " RESULTADO FINAL: PASS"
    Write-Host ""
    Write-Host "Scripts disponibles en: $DestPath"
    Write-Host ""
    Write-Host "Proximo paso - verificar entorno:"
    Write-Host "  powershell -ExecutionPolicy Bypass -File $DestPath\validate_metabase_env.ps1"
}
Write-Host "======================================="
