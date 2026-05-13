# Manual de verificación — Metabase Harness

Este archivo define los comandos canónicos de validación.

## Validar entorno base

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\validate_metabase_env.ps1
```

Valida:

- Java.
- Puerto 3000.
- Servicio Metabase.
- Archivo `metabase.jar`.
- Variables `MB_*`.

## Validar servicio

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\validate_metabase_service.ps1 -ServiceName "Metabase"
```

Valida:

- existencia del servicio;
- estado;
- tipo de inicio;
- últimos eventos relacionados.

## Validar API

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\validate_metabase_api.ps1 -BaseUrl "http://localhost:3000"
```

Valida:

- `/api/health`;
- respuesta HTTP;
- tiempo de respuesta básico.

## Interpretación

| Resultado | Significado |
|---|---|
| PASS | Se puede avanzar |
| FAIL | Hay error técnico |
| BLOCKED | Falta dato, permiso o dependencia |
| OBSERVED | No bloquea, pero debe documentarse |

## Reglas

1. No cerrar feature si el comando no fue ejecutado.
2. Pegar output sanitizado en `progress/current.md`.
3. Registrar errores nuevos en `docs/errores-conocidos.md`.
