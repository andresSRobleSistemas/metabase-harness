# Ejemplo de output para META-001

## Comando

```powershell
powershell -ExecutionPolicy Bypass -File .\validate_metabase_env.ps1
```

## Output sanitizado

```text
VALIDACION DE ENTORNO METABASE
Fecha: 2026-05-13 10:00:00
Equipo: <CLIENTE_VM>

[1] Validando Java...
PASS: Java responde.

[2] Validando puerto 3000...
PASS: Puerto 3000 disponible.

[3] Buscando servicio Metabase...
OBSERVED: No se encontró servicio asociado a Metabase.

[4] Buscando metabase.jar...
OBSERVED: metabase.jar no encontrado.

RESULTADO FINAL: OBSERVED
```

## Interpretación

La VM tiene Java y puerto disponible.
Todavía no está instalado Metabase como servicio ni existe `metabase.jar` en la ruta validada.

## Próximo paso

Avanzar con META-002.
