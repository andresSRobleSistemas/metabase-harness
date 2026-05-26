# Checklist — Instalación limpia de Metabase en VM Windows

> Uso: completar cada casilla con `[OK]` o `[FAIL]` durante la ejecución real.
> Toda evidencia va en `progress/current.md`. Todo error va en `docs/errores-conocidos.md`.
> **No saltear pasos. No marcar OK sin haber ejecutado.**

---

## Fase 0 — Prerequisitos

### 0-A: Sistema y conectividad

Ejecutar primero. Un FAIL bloquea toda la instalación.

Reemplazar `<SQL_HOST>` con el hostname o IP del SQL Server del cliente y `<SQL_PORT>` con el puerto (default: 1433 — varía por cliente):

```powershell
powershell -ExecutionPolicy Bypass -File .\validate_vm_prerequisites.ps1 -SqlHost "<SQL_HOST>" -SqlPort <SQL_PORT>
```

| # | Verificación | Estado | Resultado aceptable |
|---|---|---|---|
| A.1 | Permisos de administrador local | `[ ]` | PASS |
| A.2 | Windows Server 2016 o superior | `[ ]` | PASS |
| A.3 | RAM libre mínima 2 GB (recomendado 4 GB) | `[ ]` | PASS o OBSERVED |
| A.4 | Disco C: libre mínimo 10 GB (recomendado 20 GB) | `[ ]` | PASS o OBSERVED |
| A.5 | SQL Server accesible en puerto 1433 | `[ ]` | PASS |
| A.6 | Puerto 3000/TCP accesible desde red interna | `[ ]` | Confirmación manual |

> A.6 no es verificable desde el script — confirmar con el área de redes o TI del cliente.

---

### 0-B: Software prerequisito

Verificar antes de empezar. Si alguno falla, no continuar.

| # | Verificación | Comando | Estado | Evidencia a capturar |
|---|---|---|---|---|
| 0.1 | Java 21 instalado y en PATH | `java -version` | `[ ]` | Versión completa |
| 0.2 | JAVA_HOME definido y apunta a java.exe | Ver detalle abajo | `[ ]` | Valor de JAVA_HOME |
| 0.3 | Puerto 3000 disponible | `powershell -ExecutionPolicy Bypass -File .\validate_metabase_env.ps1 -InstallPath "C:\metabase\app"` | `[ ]` | Output del script |
| 0.4 | PostgreSQL instalado y corriendo — **PREREQUISITO DURO** | Ver detalle abajo | `[ ]` | Output completo del script |
| 0.5 | Base `metabase_internal` creada y usuario con permisos | `psql -U postgres -c "\l"` | `[ ]` | Lista de bases |
| 0.6 | `metabase.jar` disponible para copiar | Verificar acceso al archivo fuente | `[ ]` | Ruta de origen |
| 0.7 | `nssm.exe` disponible para copiar | Verificar acceso al archivo fuente | `[ ]` | Ruta de origen |

> **Python, venv, pandas, pyodbc y `bootstrap_template.py` NO son prerequisitos para la VM cliente.**
> Pertenecen al flujo de mantenimiento del template en la máquina del técnico.
>
> **Git** es opcional: solo necesario si se clona o actualiza el repo `metabase-template` para
> ejecutar el import de configuración semántica (Fase 11). No se requiere entorno de desarrollo.

---

### Detalle — Verificación 0.2: JAVA_HOME

`start-metabase.ps1` arranca Metabase usando `$env:JAVA_HOME\bin\java.exe`. Si `JAVA_HOME` no está definido, el servicio falla silenciosamente aunque `java -version` funcione.

**Paso 1 — Ver valor de JAVA_HOME:**
```powershell
$env:JAVA_HOME
```

**Paso 2 — Validar que java.exe existe en esa ruta:**
```powershell
Test-Path "$env:JAVA_HOME\bin\java.exe"
```

**Interpretación:**

| Resultado | Estado | Acción |
|---|---|---|
| JAVA_HOME definido + java.exe existe | ✅ OK | Continuar |
| JAVA_HOME vacío + java -version funciona | ⚠️ BLOQUEADO | Definir JAVA_HOME antes de continuar — ver nota abajo |
| JAVA_HOME definido + java.exe no existe | ⚠️ BLOQUEADO | JAVA_HOME apunta a ruta incorrecta — corregir |

**Cómo definir JAVA_HOME si no está:**
```powershell
[System.Environment]::SetEnvironmentVariable("JAVA_HOME","C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot","Machine")
```
Reemplazar la ruta por la real del JDK instalado. Luego abrir nueva sesión de PowerShell y revalidar.

---

### Detalle — Verificación 0.4: PostgreSQL (PREREQUISITO DURO)

PostgreSQL es la base interna recomendada para Metabase en producción.
**Si no está instalado, el estado es BLOQUEADO. No avanzar a Fase 5.**

La verificación se realiza como parte de `validate_metabase_env.ps1` (sección `[2]`).
El script detecta: servicio `postgresql*`, estado del servicio, puerto 5432 y presencia de `psql.exe`.

**Comando (mismo del paso 0.3):**
```powershell
powershell -ExecutionPolicy Bypass -File .\validate_metabase_env.ps1 -InstallPath "C:\metabase\app"
```

**Interpretación de los resultados de la sección [2]:**

| Check | PASS | OBSERVED | Acción si no es PASS |
|---|---|---|---|
| Servicio `postgresql*` | Running | No instalado / detenido | Ver instrucciones de instalación abajo |
| Puerto 5432 | Escuchando | No responde | Verificar si el servicio está corriendo |
| `psql.exe` | En PATH | Encontrado fuera de PATH / no encontrado | Agregar al PATH o usar ruta completa |

> En VM limpia sin PostgreSQL: resultado esperado `OBSERVED: PostgreSQL no instalado` — es informativo, no error crítico del script.
> Solo es BLOQUEADO para avanzar a **Fase 3 y Fase 5**. No bloquea Fases 1 y 2.

**Si PostgreSQL no está instalado:**
- Descargarlo desde `postgresql.org/download/windows/`
- Instalar versión 18 (versión validada en server-erp-prue)
- Anotar el puerto (default: 5432) y la contraseña del usuario `postgres`
- Marcar la opción "Add to PATH" durante la instalación
- Crear la base y el usuario antes de avanzar a Fase 3:

```powershell
psql -U postgres -c "CREATE DATABASE metabase_internal;"
```
```powershell
psql -U postgres -c "CREATE USER metabase_app WITH ENCRYPTED PASSWORD '<CLAVE>';"
```
```powershell
psql -U postgres -c "GRANT ALL PRIVILEGES ON DATABASE metabase_internal TO metabase_app;"
```

**Si `psql.exe` no está en PATH pero fue encontrado:** usar la ruta completa reportada por el script. Ejemplo:
```powershell
"C:\Program Files\PostgreSQL\18\bin\psql.exe" -U postgres -c "SELECT version();"
```

> ⚠️ La instalación de PostgreSQL es manual y no forma parte del instalador automatizado.
> Debe estar completa y funcionando antes de ejecutar Fase 3 y Fase 5.

---

---

## Fase 1 — Estructura de carpetas en la VM

**Manual — ejecutar cada comando por separado.**

| # | Comando | Estado | Evidencia a capturar |
|---|---|---|---|
| 1.1 | `New-Item -ItemType Directory -Force -Path "C:\metabase\app"` | `[ ]` | Confirmación de creación |
| 1.2 | `New-Item -ItemType Directory -Force -Path "C:\metabase\config"` | `[ ]` | Confirmación de creación |
| 1.3 | `New-Item -ItemType Directory -Force -Path "C:\metabase\logs"` | `[ ]` | Confirmación de creación |
| 1.4 | `New-Item -ItemType Directory -Force -Path "C:\metabase\nssm"` | `[ ]` | Confirmación de creación |
| 1.5 | `New-Item -ItemType Directory -Force -Path "C:\metabase\backup"` | `[ ]` | Confirmación de creación |

**Verificación:**
```powershell
Get-ChildItem C:\metabase
```
Evidencia esperada: 5 carpetas (`app`, `backup`, `config`, `logs`, `nssm`).

---

## Fase 2 — Copiar archivos a la VM

> ⚠️ **Fuente preferida:** usar el paquete controlado Roble (`\\roble-share\metabase-installers\metabase-vX.Y.Z-validada\`).
> No descargar `metabase.jar` ni `nssm.exe` directamente desde internet sin validación previa.
> Ver sección **Future enhancement** al final de este documento.

**Manual — copiar desde el paquete Roble validado o fuente alternativa documentada.**

| # | Archivo | Destino en VM | Estado | Evidencia a capturar |
|---|---|---|---|---|
| 2.1 | `metabase.jar` | `C:\metabase\app\metabase.jar` | `[ ]` | Tamaño del archivo |
| 2.2 | `nssm.exe` | `C:\metabase\nssm\nssm.exe` | `[ ]` | Confirmación de copia |
| 2.3 | Scripts del arnés (`scripts\*.ps1`) | `C:\Users\Administrador\Desktop\scripts\` | `[ ]` | Lista de archivos copiados |

**Verificación:**
```powershell
Get-Item "C:\metabase\app\metabase.jar" | Select-Object Name, Length
```
```powershell
Get-Item "C:\metabase\nssm\nssm.exe" | Select-Object Name
```

---

## Fase 3 — Crear `metabase-env.ps1`

**Manual — crear el archivo con los datos del cliente.**

Copiar la plantilla de `docs/manual-instalacion-metabase.md §5` y completar los valores reales. Guardar en:

```
C:\metabase\config\metabase-env.ps1
```

**Verificación:**
```powershell
powershell -ExecutionPolicy Bypass -File C:\Users\Administrador\Desktop\scripts\validate_metabase_db_env.ps1 -EnvFile "C:\metabase\config\metabase-env.ps1"
```

| Estado esperado | RESULTADO FINAL: PASS — 6 variables presentes |
|---|---|
| Evidencia a capturar | Output completo del script (sanitizado) |

---

## Fase 4 — Crear `start-metabase.ps1`

**Manual — crear el archivo de arranque en la VM.**

Crear el archivo `C:\metabase\start-metabase.ps1` con exactamente este contenido:

```powershell
. "C:\metabase\config\metabase-env.ps1"
Set-Location "C:\metabase\app"
& "$env:JAVA_HOME\bin\java.exe" $env:JAVA_OPTS.Split(" ") -jar "C:\metabase\app\metabase.jar"
```

**Verificación:**
```powershell
Get-Content "C:\metabase\start-metabase.ps1"
```

| Estado esperado | 3 líneas exactas — sin modificaciones |
|---|---|
| Evidencia a capturar | Output de Get-Content |

---

## Fase 5 — Instalar servicio con NSSM

**Manual — ejecutar cada comando en PowerShell como Administrador.**

> ⚠️ Procedimiento reconstruido desde servicio existente en server-erp-odon.
> Pendiente de validación desde cero. Registrar cualquier desvío en `docs/errores-conocidos.md`.

| # | Comando | Estado |
|---|---|---|
| 5.1 | `C:\metabase\nssm\nssm.exe install Metabase powershell.exe` | `[ ]` |
| 5.2 | `C:\metabase\nssm\nssm.exe set Metabase AppParameters "-ExecutionPolicy Bypass -File C:\metabase\start-metabase.ps1"` | `[ ]` |
| 5.3 | `C:\metabase\nssm\nssm.exe set Metabase AppDirectory C:\metabase\app` | `[ ]` |
| 5.4 | `C:\metabase\nssm\nssm.exe set Metabase AppExit Default Restart` | `[ ]` |
| 5.5 | `C:\metabase\nssm\nssm.exe set Metabase AppStdout C:\metabase\logs\metabase-stdout.log` | `[ ]` |
| 5.6 | `C:\metabase\nssm\nssm.exe set Metabase AppStderr C:\metabase\logs\metabase-stderr.log` | `[ ]` |
| 5.7 | `C:\metabase\nssm\nssm.exe set Metabase AppRotateFiles 1` | `[ ]` |
| 5.8 | `C:\metabase\nssm\nssm.exe set Metabase AppRotateOnline 1` | `[ ]` |
| 5.9 | `C:\metabase\nssm\nssm.exe set Metabase AppRotateBytes 10485760` | `[ ]` |
| 5.10 | `C:\metabase\nssm\nssm.exe set Metabase DisplayName "Metabase - Plataforma de Reportes"` | `[ ]` |
| 5.11 | `C:\metabase\nssm\nssm.exe set Metabase Description "Servicio de reportes Metabase. Puerto 3000."` | `[ ]` |
| 5.12 | `C:\metabase\nssm\nssm.exe set Metabase Start SERVICE_AUTO_START` | `[ ]` |

**Verificación de la configuración antes de iniciar:**

> ⚠️ `nssm dump` no está disponible en NSSM 2.24 — devuelve la ayuda general. Ver ERROR-007.
> Usar `nssm get` por parámetro:

```powershell
C:\metabase\nssm\nssm.exe get Metabase AppDirectory ; C:\metabase\nssm\nssm.exe get Metabase AppStdout ; C:\metabase\nssm\nssm.exe get Metabase AppStderr ; C:\metabase\nssm\nssm.exe get Metabase AppExit Default ; C:\metabase\nssm\nssm.exe get Metabase AppRotateFiles ; C:\metabase\nssm\nssm.exe get Metabase AppRotateOnline ; C:\metabase\nssm\nssm.exe get Metabase AppRotateBytes
```

| Estado esperado | 7 valores en orden: ruta app, stdout, stderr, Restart, 1, 1, 10485760 |
|---|---|
| Evidencia a capturar | Output de los 7 `nssm get` |

---

## Fase 6 — Primer arranque

**⚠️ El primer arranque puede tardar entre 3 y 8 minutos.** Metabase crea y migra su base interna. No interrumpir.

| # | Paso | Comando | Estado |
|---|---|---|---|
| 6.1 | Iniciar el servicio | `Start-Service -Name Metabase` | `[ ]` |
| 6.2 | Verificar que el servicio está Running | `powershell -ExecutionPolicy Bypass -File C:\Users\Administrador\Desktop\scripts\validate_metabase_service.ps1 -ServiceName "Metabase"` | `[ ]` |
| 6.3 | Esperar entre 3 y 8 minutos antes de validar la API | — | `[ ]` |
| 6.4 | Validar que la API responde | `powershell -ExecutionPolicy Bypass -File C:\Users\Administrador\Desktop\scripts\validate_metabase_api.ps1 -BaseUrl "http://localhost:3000"` | `[ ]` |

**Si la API no responde después de 8 minutos:**

```powershell
Get-Content "C:\metabase\logs\metabase-stderr.log" -Tail 30
```

Pegar las últimas 30 líneas en `docs/errores-conocidos.md` con nuevo ERROR-XXX.

| Evidencia a capturar | Output de validate_metabase_service.ps1 + validate_metabase_api.ps1 |
|---|---|

---

## Fase 7 — Validación post-instalación

Ejecutar en orden. Todos deben terminar en PASS.

| # | Script | Comando | Estado | Evidencia |
|---|---|---|---|---|
| 7.1 | Entorno base | `powershell -ExecutionPolicy Bypass -File C:\Users\Administrador\Desktop\scripts\validate_metabase_env.ps1 -InstallPath "C:\metabase\app"` | `[ ]` | Output completo |
| 7.2 | Servicio | `powershell -ExecutionPolicy Bypass -File C:\Users\Administrador\Desktop\scripts\validate_metabase_service.ps1 -ServiceName "Metabase"` | `[ ]` | Output completo |
| 7.3 | API | `powershell -ExecutionPolicy Bypass -File C:\Users\Administrador\Desktop\scripts\validate_metabase_api.ps1 -BaseUrl "http://localhost:3000"` | `[ ]` | Output completo |
| 7.4 | Config DB | `powershell -ExecutionPolicy Bypass -File C:\Users\Administrador\Desktop\scripts\validate_metabase_db_env.ps1 -EnvFile "C:\metabase\config\metabase-env.ps1"` | `[ ]` | Output completo |
| 7.5 | Login | `powershell -ExecutionPolicy Bypass -File C:\Users\Administrador\Desktop\scripts\validate_metabase_login.ps1` | `[ ]` | HTTP 200 |

---

## Fase 8 — Wizard inicial de Metabase

**Prerequisito:** API respondiendo en Fase 6 (`/api/health` HTTP 200).

Acceder desde el navegador a `http://localhost:3000` (o la URL interna del cliente) y completar el asistente de configuración inicial.

| # | Paso | Estado |
|---|---|---|
| 8.1 | Seleccionar idioma | `[ ]` |
| 8.2 | Crear usuario admin con email `admin.roble@<dominio-cliente>` | `[ ]` |
| 8.3 | Completar el wizard (se puede saltar la conexión de base de datos) | `[ ]` |
| 8.4 | Confirmar acceso con las credenciales creadas | `[ ]` |

> El email del admin debe seguir el patrón `admin.roble@<dominio-cliente>`.
> Las credenciales deben registrarse en el sistema de gestión del equipo — NO en este repo.

---

## Fase 9 — Crear usuario SQL Server `metabase_reader`

**Prerequisito:** Acceso administrativo al SQL Server del cliente.

Ejecutar en SQL Server Management Studio o equivalente, con un usuario administrador:

```sql
USE master;
CREATE LOGIN metabase_reader WITH PASSWORD = '<CLAVE>';
USE <BASE_CLIENTE>;
CREATE USER metabase_reader FOR LOGIN metabase_reader;
EXEC sp_addrolemember 'db_datareader', 'metabase_reader';
```

| # | Verificación | Estado |
|---|---|---|
| 9.1 | Usuario `metabase_reader` creado en SQL Server | `[ ]` |
| 9.2 | Permiso `db_datareader` asignado en la base del cliente | `[ ]` |
| 9.3 | Credenciales registradas fuera del repo | `[ ]` |

---

## Fase 10 — Configurar conexión SQL Server en Metabase

**Prerequisito:** Fase 8 (wizard completado) y Fase 9 (usuario `metabase_reader` creado).

Reemplazar los parámetros con los datos reales del cliente:

```powershell
powershell -ExecutionPolicy Bypass -File C:\Users\Administrador\Desktop\scripts\connect_metabase_sqlserver.ps1 -DbHost "<SQL_HOST>" -DbPort 1433 -DbName "<BASE_CLIENTE>" -DbUser "metabase_reader" -ConnName "<BASE_CLIENTE> - Reportes"
```

| # | Verificación | Estado | Evidencia a capturar |
|---|---|---|---|
| 10.1 | Conexión creada en Metabase | `[ ]` | ID, nombre y motor reportados |
| 10.2 | Consulta de prueba ejecutada correctamente | `[ ]` | PASS de `validate_metabase_query.ps1 -DatabaseId <ID>` |

---

## Fase 11 — Importar configuración semántica del template

**Prerequisito:** Fase 10 completa. Repo `metabase-template` disponible.

> Pendiente de documentar procedimiento de importación.
> Ver `metabase-template/export/` para el detalle de archivos a importar.

| # | Paso | Estado |
|---|---|---|
| 11.1 | Clonar o actualizar repo `metabase-template` (Git requerido solo aquí) | `[ ]` |
| 11.2 | Ejecutar import desde carpeta `export/` según instrucciones del repo | `[ ]` |
| 11.3 | Verificar dashboards y preguntas importados en Metabase | `[ ]` |

---

## Fase 12 — Smoke tests finales

Todos deben terminar en PASS antes de entregar al cliente.

| # | Script | Comando | Estado | Evidencia |
|---|---|---|---|---|
| 12.1 | Entorno | `powershell -ExecutionPolicy Bypass -File C:\Users\Administrador\Desktop\scripts\validate_metabase_env.ps1 -InstallPath "C:\metabase\app"` | `[ ]` | PASS |
| 12.2 | Servicio | `powershell -ExecutionPolicy Bypass -File C:\Users\Administrador\Desktop\scripts\validate_metabase_service.ps1 -ServiceName "Metabase"` | `[ ]` | PASS |
| 12.3 | API | `powershell -ExecutionPolicy Bypass -File C:\Users\Administrador\Desktop\scripts\validate_metabase_api.ps1 -BaseUrl "http://localhost:3000"` | `[ ]` | PASS |
| 12.4 | Login | `powershell -ExecutionPolicy Bypass -File C:\Users\Administrador\Desktop\scripts\validate_metabase_login.ps1` | `[ ]` | HTTP 200 |
| 12.5 | Bases conectadas | `powershell -ExecutionPolicy Bypass -File C:\Users\Administrador\Desktop\scripts\validate_metabase_databases.ps1` | `[ ]` | Base del cliente visible |
| 12.6 | Consulta SQL | `powershell -ExecutionPolicy Bypass -File C:\Users\Administrador\Desktop\scripts\validate_metabase_query.ps1 -DatabaseId <ID>` | `[ ]` | PASS — filas devueltas |

---

## Fase 13 — Backup inicial

**Prerequisito:** Fases 1-12 completas. Smoke tests en PASS.

| # | Paso | Comando | Estado |
|---|---|---|---|
| 13.1 | Backup de `metabase-env.ps1` | `Copy-Item "C:\metabase\config\metabase-env.ps1" "C:\metabase\backup\metabase-env_<FECHA>.ps1"` | `[ ]` |
| 13.2 | Backup de `start-metabase.ps1` | `Copy-Item "C:\metabase\start-metabase.ps1" "C:\metabase\backup\start-metabase_<FECHA>.ps1"` | `[ ]` |
| 13.3 | Backup de base PostgreSQL | `pg_dump -U metabase_app -d metabase_internal -f "C:\metabase\backup\metabase_internal_<FECHA>.sql"` | `[ ]` |
| 13.4 | Verificar archivos en backup | `powershell -ExecutionPolicy Bypass -Command "Get-ChildItem C:\metabase\backup"` | `[ ]` |

---

## Registro de errores

Si algún paso falla, documentar en `docs/errores-conocidos.md` con esta información:

- Número de fase y paso (ej: Fase 5.3)
- Comando ejecutado
- Output sanitizado
- Causa probable
- Si fue resuelto o sigue pendiente

---

---

## Future enhancement — Paquete versionado de instalación Metabase

> **Estado:** No implementado. Documentado como criterio operativo para implementación futura.
> **Prioridad:** Alta — aplicar antes de la segunda instalación en cliente real.

### Problema que resuelve

Actualmente `metabase.jar` y `nssm.exe` se copian caso a caso desde fuentes no controladas.
Esto genera riesgo de inconsistencia de versiones entre la VM de pruebas/template y las VMs cliente,
y complica las actualizaciones masivas y el rollback.

### Solución propuesta

Mantener una carpeta compartida interna Roble como fuente única de verdad para instalaciones:

```
\\roble-share\metabase-installers\
 └── metabase-vX.Y.Z-validada\
      └── metabase-runtime-vX.Y.Z-validada.zip
```

#### Contenido del ZIP

```
metabase-runtime-vX.Y.Z-validada.zip
 ├── app\metabase.jar
 ├── nssm\nssm.exe
 ├── config\metabase-env.example.ps1
 ├── scripts\validate_metabase_env.ps1
 ├── scripts\install-metabase-service.ps1   (cuando exista)
 ├── README.md
 ├── VERSION.txt
 └── CHECKSUMS.txt
```

#### Contenido del README.md del paquete

El `README.md` incluido en el ZIP debe documentar:

1. **Contenido del paquete** — lista de archivos y propósito de cada uno.
2. **Versión exacta de Metabase incluida** — ej. `v0.59.6.3`.
3. **VM/template desde la que fue validada** — ej. `server-erp-fore`.
4. **Fecha de validación** y número de checklist completado.
5. **Responsable técnico** que validó y generó el paquete.
6. **Rutas destino en la VM cliente:**
   - `app\metabase.jar` → `C:\metabase\app\metabase.jar`
   - `nssm\nssm.exe` → `C:\metabase\nssm\nssm.exe`
   - `scripts\*.ps1` → `C:\Users\Administrador\Desktop\scripts\`
7. **Comandos de copia/descompresión** en PowerShell (una línea).
8. **Validaciones posteriores a la copia:**
   - `Test-Path C:\metabase\app\metabase.jar`
   - `Test-Path C:\metabase\nssm\nssm.exe`
   - Verificar tamaño del JAR contra `CHECKSUMS.txt`
   - Ejecutar `validate_metabase_env.ps1 -InstallPath "C:\metabase\app"`
9. **Advertencia:** no reemplazar archivos por versiones descargadas manualmente sin validación previa en VM template/pruebas.
10. **Procedimiento de actualización masiva:**
    - Validar nueva versión en VM de pruebas/template con checklist completo.
    - Generar nuevo ZIP versionado y publicar en `\\roble-share\metabase-installers\`.
    - Probar import/export del template semántico con la nueva versión.
    - Documentar cambios en `CHANGELOG` del paquete.
    - Planificar ventana de mantenimiento con el cliente.
    - Actualizar VMs cliente de forma controlada, una por vez.
    - Mantener el ZIP anterior como rollback hasta confirmar estabilidad.

### Criterio operativo (vigente desde ahora)

| Fuente | Permitido |
|---|---|
| Paquete Roble validado (`\\roble-share\...`) | ✅ Preferida |
| Copia desde otra VM Roble ya instalada con la misma versión | ✅ Aceptable con verificación de versión |
| Descarga directa desde `metabase.io` o `github.com/metabase` | ⚠️ Solo si no hay paquete disponible — documentar versión y hash |
| Descarga "latest" sin verificación | ❌ No permitido |

### Tarea pendiente para implementar

- [ ] Definir ruta real de `\\roble-share\` (servidor, permisos, acceso desde VMs cliente).
- [ ] Generar el primer paquete `metabase-runtime-v0.59.6.3-validada.zip` desde server-erp-odon.
- [ ] Crear plantilla de `README.md` y `CHECKSUMS.txt` para el paquete.
- [ ] Crear script `generate_metabase_package.ps1` que arme y valide el ZIP.
- [ ] Actualizar Fase 2 de este checklist con el comando de descompresión desde la red.

---

## Estado del checklist

| Campo | Valor |
|---|---|
| VM de prueba | server-erp-fore |
| Cliente | Forestal |
| Fecha de ejecución | 2026-05-14 / 2026-05-15 |
| Técnico | Andrés Santa Cruz |
| Fases completadas | 0 a 8 (incluyendo conexion SQL Server via wizard) |
| Resultado parcial | EN REVISION — Fases 11-13 pendientes |
| Evidencia en progress/ | `progress/current.md` |

### Notas de ejecucion

- **Fase 9:** no aplicable — usuario INFORMES preexistente en SQL Server. No fue necesario crear `metabase_reader`.
- **Fase 10:** completada via wizard en Fase 8. Puerto SQL Server: 1440 (parametro por cliente).
- **Fases 11-13:** pendientes de ejecutar.
