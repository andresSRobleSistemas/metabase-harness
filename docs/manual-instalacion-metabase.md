# Manual definitivo — Instalación y configuración de Metabase

> Este documento se completa únicamente con pasos probados con éxito.

## 1. Alcance

Este manual describe cómo instalar, configurar, parametrizar y validar Metabase para clientes.

## 2. Arquitectura recomendada

```text
Windows VM
 └── C:\metabase\
      ├── app\metabase.jar
      ├── backup\                    ← backups de config y BD
      ├── config\metabase-env.ps1   ← variables por cliente
      ├── logs\                      ← stdout y stderr rotados
      ├── nssm\nssm.exe
      └── start-metabase.ps1        ← script de arranque
```

La base interna de Metabase es **PostgreSQL local** (recomendado para producción).
NSSM ejecuta `start-metabase.ps1`, que carga `metabase-env.ps1` y lanza el JAR.

## 3. Prevalidación del entorno

### Objetivo

Confirmar que la VM está preparada para ejecutar Metabase.

### Script

```powershell
powershell -ExecutionPolicy Bypass -File .\validate_metabase_env.ps1
```

### Resultado esperado

- Java disponible.
- Puerto 3000 disponible o identificado.
- Servicio Metabase inexistente o identificado.
- Archivo `metabase.jar` ubicado.
- Variables de entorno revisadas.

### Resultado obtenido (server-erp-odon · 2026-05-13)

| Check | Resultado |
|---|---|
| Java | OpenJDK 21.0.11 LTS (Temurin) |
| metabase.jar | `C:\metabase\app\metabase.jar` |
| Puerto 3000 | En uso — Metabase activo |
| Servicio | Running · Automatic |

### Estado

Validado. Ver evidencia completa en `progress/current.md`.

## 4. Instalación como servicio Windows

### Prerequisitos confirmados

- Java 21 LTS instalado y en PATH.
- `JAVA_HOME` definido y apuntando a `$env:JAVA_HOME\bin\java.exe` — requerido por `start-metabase.ps1`.
- PostgreSQL instalado y accesible — **prerequisito duro, no automatizado**.
- Base `metabase_internal` y usuario `metabase_app` creados en PostgreSQL.
- `metabase.jar` ubicado en `C:\metabase\app\` (ruta de referencia).
- Puerto 3000 disponible (o identificado si ya está en uso).

> Ver `docs/checklist-instalacion-limpia.md §0` para los comandos de verificación de cada prerequisito.

### Procedimiento de instalación

> Validado en server-erp-fore (Forestal) · 2026-05-15. Primera instalación desde cero completada.
> Ver evidencia completa en `progress/current.md`.

### Estructura de instalación de referencia

```
C:\metabase\
 ├── app\metabase.jar
 ├── backup\
 ├── config\metabase-env.ps1
 ├── logs\
 ├── nssm\nssm.exe
 └── start-metabase.ps1
```

### Script de arranque — `C:\metabase\start-metabase.ps1`

```powershell
. "C:\metabase\config\metabase-env.ps1"
Set-Location "C:\metabase\app"
& "$env:JAVA_HOME\bin\java.exe" $env:JAVA_OPTS.Split(" ") -jar "C:\metabase\app\metabase.jar"
```

### Procedimiento con NSSM (reconstruido de server-erp-odon · 2026-05-13)

```powershell
C:\metabase\nssm\nssm.exe install Metabase powershell.exe
```
```powershell
C:\metabase\nssm\nssm.exe set Metabase AppParameters "-ExecutionPolicy Bypass -File C:\metabase\start-metabase.ps1"
```
```powershell
C:\metabase\nssm\nssm.exe set Metabase AppDirectory C:\metabase\app
```
```powershell
C:\metabase\nssm\nssm.exe set Metabase AppExit Default Restart
```
```powershell
C:\metabase\nssm\nssm.exe set Metabase AppStdout C:\metabase\logs\metabase-stdout.log
```
```powershell
C:\metabase\nssm\nssm.exe set Metabase AppStderr C:\metabase\logs\metabase-stderr.log
```
```powershell
C:\metabase\nssm\nssm.exe set Metabase AppRotateFiles 1
```
```powershell
C:\metabase\nssm\nssm.exe set Metabase DisplayName "Metabase - Plataforma de Reportes"
```
```powershell
C:\metabase\nssm\nssm.exe set Metabase Start SERVICE_AUTO_START
```
```powershell
Start-Service -Name Metabase
```

> Procedimiento reconstruido desde servicio existente. Pendiente de prueba en instalación desde cero.

### Validación post-instalación

```powershell
powershell -ExecutionPolicy Bypass -File .\validate_metabase_service.ps1 -ServiceName "Metabase"
```
```powershell
powershell -ExecutionPolicy Bypass -File .\validate_metabase_api.ps1 -BaseUrl "http://localhost:3000"
```

### Resultado esperado

| Check | Resultado |
|---|---|
| Servicio | Running · Automatic · LocalSystem |
| API /api/health | HTTP 200 · `{"status":"ok"}` |

### Estado

Validado en server-erp-fore (Forestal) · 2026-05-15. Ver `docs/checklist-instalacion-limpia.md`.

## 5. Parametrización por cliente

### Archivo de configuración

Cada cliente tiene su propio archivo en:

```
C:\metabase\config\metabase-env.ps1
```

Este archivo es cargado por `start-metabase.ps1` al iniciar el servicio. **No contiene credenciales en el repositorio** — se crea manualmente en cada VM.

### Plantilla por cliente

```powershell
# Configuración de Metabase para el cliente: <NOMBRE_CLIENTE>
# Generado el: <FECHA>
# Versión Metabase: <VERSION>

# === Base interna (PostgreSQL recomendado para producción) ===
$env:MB_DB_TYPE   = "postgres"
$env:MB_DB_HOST   = "localhost"
$env:MB_DB_PORT   = "5432"
$env:MB_DB_DBNAME = "metabase_internal"
$env:MB_DB_USER   = "metabase_app"
$env:MB_DB_PASS   = "<REDACTED>"

# === Servidor web ===
$env:MB_JETTY_HOST = "0.0.0.0"
$env:MB_JETTY_PORT = "3000"
$env:MB_SITE_URL   = "http://<VM_HOSTNAME>:3000"
$env:MB_SITE_NAME  = "<NOMBRE_CLIENTE> - Reportes"

# === Política de passwords ===
$env:MB_PASSWORD_COMPLEXITY = "strong"
$env:MB_PASSWORD_LENGTH     = "10"

# === Java tuning ===
$env:JAVA_OPTS = "-Xmx768m -Xms256m"

# === Logs ===
$env:MB_LOG_DIR = "C:\metabase\logs"
```

### Variables clave

| Variable | Descripción | Valor de referencia |
|---|---|---|
| MB_DB_TYPE | Motor de la base interna de Metabase | postgres |
| MB_DB_HOST | Host del servidor PostgreSQL | localhost |
| MB_DB_PORT | Puerto PostgreSQL | 5432 |
| MB_DB_DBNAME | Nombre de la base interna | metabase_internal |
| MB_DB_USER | Usuario PostgreSQL | metabase_app |
| MB_DB_PASS | Contraseña PostgreSQL | \<REDACTED\> |
| MB_JETTY_HOST | Interface de escucha del servidor web | 0.0.0.0 |
| MB_JETTY_PORT | Puerto web de Metabase | 3000 |
| MB_SITE_URL | URL pública o interna de acceso | http://\<host\>:3000 |
| MB_PASSWORD_COMPLEXITY | Complejidad mínima de contraseñas | strong |
| JAVA_OPTS | Parámetros JVM (memoria) | -Xmx768m -Xms256m |

### Estado

Validado en server-erp-odon (Odonto Misiones) · 2026-05-13.

## 6. Validación de API

### Scripts disponibles

```powershell
powershell -ExecutionPolicy Bypass -File .\validate_metabase_api.ps1 -BaseUrl "http://localhost:3000"
```
```powershell
powershell -ExecutionPolicy Bypass -File .\validate_metabase_login.ps1
```

### Endpoints validados

| Endpoint | Método | Resultado esperado |
|---|---|---|
| /api/health | GET | HTTP 200 · `{"status":"ok"}` |
| /api/session/properties | GET | HTTP 200 · versión y setup confirmados |
| /api/session | POST | HTTP 200 · login exitoso |

### Notas

- El script `validate_metabase_login.ps1` solicita usuario y contraseña interactivamente. No expone credenciales en pantalla.
- Un HTTP 401 en el login indica credenciales incorrectas, no un problema del servicio.
- El email admin por defecto sigue el patrón `admin.roble@<dominio-cliente>`.

### Estado

Validado en server-erp-odon (Odonto Misiones) · 2026-05-13.

## 7. Conexión a base de datos de reportes

### Script

```powershell
powershell -ExecutionPolicy Bypass -File .\connect_metabase_sqlserver.ps1
```

Parámetros por defecto (ajustar por cliente):

| Parámetro | Descripción | Ejemplo |
|---|---|---|
| `-DbHost` | Host SQL Server | sql.internal.roble |
| `-DbPort` | Puerto SQL Server — **varía por cliente** | 1433 (default), 1440 (Forestal) |
| `-DbName` | Nombre de la base | Roble0000 |
| `-DbUser` | Usuario de solo lectura | INFORMES |
| `-ConnName` | Nombre visible en Metabase | Roble0000 - Reportes |

### Resultado esperado

```
PASS: Base de datos creada en Metabase.
  ID    : 2
  Nombre: Roble0000 - Reportes
  Motor : sqlserver
```

### Estado

Validado en server-erp-odon (Odonto Misiones) · 2026-05-13.

## 8. Generación de templates SQL

### Ubicación

```
templates/sql/
 ├── 00_listar_tablas.sql      ← exploración inicial
 ├── 01_columnas_tabla.sql     ← estructura de una tabla
 └── 02_template_reporte.sql   ← base para reportes
```

### Uso

1. Copiar el template a Metabase → New Question → Native Query.
2. Seleccionar la base del cliente.
3. Reemplazar los campos marcados con `<CAMPO>`.
4. Ejecutar y guardar como pregunta reutilizable.

### Cómo replicar en otro cliente

1. Crear `C:\metabase\config\metabase-env.ps1` con los datos del nuevo cliente.
2. Reiniciar el servicio: `Restart-Service -Name Metabase`
3. Ejecutar `connect_metabase_sqlserver.ps1` apuntando a la base del nuevo cliente.
4. Validar con `validate_metabase_query.ps1 -DatabaseId <ID>`.

### Estado

Validado en server-erp-odon (Odonto Misiones) · 2026-05-13.

## 9. Consultas SQL para Metabase

### Validación de consulta

```powershell
powershell -ExecutionPolicy Bypass -File .\validate_metabase_query.ps1
```

Parámetros:

| Parámetro | Default | Descripción |
|---|---|---|
| `-DatabaseId` | 2 | ID de la base en Metabase |
| `-Query` | SELECT TOP 5... | Consulta SQL a ejecutar |

### Resultado esperado

```
PASS: Consulta ejecutada correctamente.
  Columnas : TABLE_NAME, TABLE_TYPE
  Filas    : 5
```

### Estado

Validado en server-erp-odon · base Roble0000 · 2026-05-13.

## 10. Validación de informes

Pendiente.
