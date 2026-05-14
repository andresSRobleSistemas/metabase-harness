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

## Validar configuración de base de datos

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\validate_metabase_db_env.ps1 -EnvFile "C:\metabase\config\metabase-env.ps1"
```

Valida:

- existencia del archivo `metabase-env.ps1`;
- carga de variables via dot-source;
- presencia de: `MB_DB_TYPE`, `MB_DB_HOST`, `MB_DB_PORT`, `MB_DB_DBNAME`, `MB_DB_USER`, `MB_DB_PASS`.

> Las variables MB_* no están en el entorno del sistema — viven en `metabase-env.ps1`
> cargado por dot-source. Este script debe apuntar siempre a ese archivo con `-EnvFile`.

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
