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

## Generar configuración de cliente (Etapa 2)

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\generate_metabase_config.ps1 -DryRun
```

Modo `-DryRun`: muestra el contenido que se generaría sin escribir ningún archivo. `MB_DB_PASS` aparece como `<REDACTED>`.

Para generar el archivo real:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\generate_metabase_config.ps1 -OutputPath "C:\metabase\config\metabase-env.ps1"
```

El script solicita interactivamente:

| Parámetro | Default |
|---|---|
| Nombre del cliente | — (requerido) |
| MB_SITE_URL | — (requerido) |
| Puerto Metabase | `3000` |
| Host DB | `localhost` |
| Puerto DB | `5432` |
| Nombre DB | `metabase_internal` |
| Usuario DB | `metabase_app` |
| Password DB | — (requerido, entrada segura) |

> El archivo generado contiene credenciales. No subir al repositorio.
> Validar el resultado con `validate_metabase_db_env.ps1 -EnvFile "C:\metabase\config\metabase-env.ps1"`.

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
