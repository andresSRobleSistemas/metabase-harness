param(
    [Parameter(Mandatory=$true)][string]$ClientName,
    [string]$FeatureId = "META-001"
)

$SafeClient = $ClientName.ToLower().Replace(" ", "_")
$Path = "progress/${FeatureId}_${SafeClient}.md"

@"
# $FeatureId - $ClientName

## Contexto

Cliente: <CLIENTE>
Fecha: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')

## Objetivo

Registrar evidencia de validacion Metabase.

## Comandos ejecutados

Pendiente.

## Output sanitizado

Pendiente.

## Resultado

Pendiente.

## Errores detectados

Pendiente.

## Proximo paso

Pendiente.
"@ | Set-Content -Path $Path -Encoding UTF8

Write-Host "Archivo creado: $Path"
