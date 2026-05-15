# Ficha de parametrización por cliente — Metabase

> Uso: completar una sección por cliente antes de crear `metabase-env.ps1` en la VM.
> La contraseña `MB_DB_PASS` se completa directamente en la VM — nunca se documenta aquí.
> Ver plantilla en `docs/templates/metabase-env.template.ps1`.

---

## Estructura de parámetros

| Parámetro | Descripción | Valor por defecto |
|---|---|---|
| `NOMBRE_CLIENTE` | Nombre del cliente (usado en `MB_SITE_NAME`) | — |
| `FECHA` | Fecha de generación del archivo | — |
| `VERSION_METABASE` | Versión exacta del JAR instalado | — |
| `TECNICO` | Responsable técnico de la instalación | — |
| `MB_DB_HOST` | Host del servidor PostgreSQL | `localhost` |
| `MB_DB_PORT` | Puerto PostgreSQL | `5432` |
| `MB_DB_DBNAME` | Nombre de la base interna de Metabase | `metabase_internal` |
| `MB_DB_USER` | Usuario PostgreSQL para Metabase | `metabase_app` |
| `MB_DB_PASS` | Contraseña PostgreSQL — **solo en VM, nunca en repo** | — |
| `MB_JETTY_PORT` | Puerto web de Metabase | `3000` |
| `MB_SITE_URL` | URL interna de acceso para los usuarios | — |
| `JAVA_OPTS` | Parámetros JVM — ajustar según RAM disponible | `-Xmx768m -Xms256m` |

---

## Criterio para JAVA_OPTS

| RAM total de la VM | JAVA_OPTS recomendado |
|---|---|
| 4 GB | `-Xmx768m -Xms256m` |
| 8 GB | `-Xmx1536m -Xms512m` |
| 16 GB o más | `-Xmx3g -Xms1g` |

---

## Clientes configurados

---

### Cliente: Forestal

| Parámetro | Valor |
|---|---|
| `NOMBRE_CLIENTE` | Forestal |
| `VERSION_METABASE` | v0.59.6.3 |
| `VM` | server-erp-fore |
| `MB_DB_HOST` | localhost |
| `MB_DB_PORT` | 5432 |
| `MB_DB_DBNAME` | metabase_internal |
| `MB_DB_USER` | metabase_app |
| `MB_DB_PASS` | — (gestionada en la VM) |
| `MB_JETTY_PORT` | 3000 |
| `MB_SITE_URL` | `http://vm_forestal.internal.roble:3000` |
| `MB_SITE_NAME` | Forestal - Reportes |
| `JAVA_OPTS` | `-Xmx768m -Xms256m` |
| `PostgreSQL` | 18.4 |
| `SQL Server host` | sql.internal.roble |
| `SQL Server puerto` | 1440 |
| `SQL Server base` | Roble0003 |
| `SQL Server usuario` | INFORMES (preexistente) |
| `Conexion Metabase` | Roble0003 - Reportes |
| `Estado` | Activo — instalacion completa 2026-05-15 · Fase 11 pendiente (repo metabase-template) |

---

### Cliente: Odonto Misiones

| Parámetro | Valor |
|---|---|
| `NOMBRE_CLIENTE` | Odonto Misiones |
| `VERSION_METABASE` | v0.59.6.3 |
| `VM` | server-erp-odon |
| `MB_DB_HOST` | localhost |
| `MB_DB_PORT` | 5432 |
| `MB_DB_DBNAME` | metabase_internal |
| `MB_DB_USER` | metabase_app |
| `MB_DB_PASS` | — (gestionada en la VM) |
| `MB_JETTY_PORT` | 3000 |
| `MB_SITE_URL` | `http://vm_odonto.internal.roble:3000` |
| `MB_SITE_NAME` | Odonto Misiones - Reportes |
| `JAVA_OPTS` | `-Xmx768m -Xms256m` |
| `PostgreSQL` | 16 |
| `Estado` | Activo — validado 2026-05-13 |

---

## Cómo agregar un nuevo cliente

1. Copiar una sección existente como base.
2. Completar todos los parámetros excepto `MB_DB_PASS`.
3. Crear `C:\metabase\config\metabase-env.ps1` en la VM del cliente usando una de estas opciones:
   - **Manual:** usar `docs/templates/metabase-env.template.ps1` como base y reemplazar placeholders.
   - **Generador (Etapa 2):** ejecutar `scripts/generate_metabase_config.ps1` en la VM — ver `docs/verification.md`.
4. Completar `MB_DB_PASS` directamente en la VM — no registrarlo aquí.
5. Validar con `validate_metabase_db_env.ps1 -EnvFile "C:\metabase\config\metabase-env.ps1"`.
