# Checklist — Instalación limpia de Metabase en VM Windows

> Uso: completar cada casilla con `[OK]` o `[FAIL]` durante la ejecución real.
> Toda evidencia va en `progress/current.md`. Todo error va en `docs/errores-conocidos.md`.
> **No saltear pasos. No marcar OK sin haber ejecutado.**

---

## Fase 0 — Prerequisitos

Verificar antes de empezar. Si alguno falla, no continuar.

| # | Verificación | Comando | Estado | Evidencia a capturar |
|---|---|---|---|---|
| 0.1 | Java 21 instalado y en PATH | `java -version` | `[ ]` | Versión completa |
| 0.2 | JAVA_HOME definido y apunta a java.exe | Ver detalle abajo | `[ ]` | Valor de JAVA_HOME |
| 0.3 | Puerto 3000 disponible | `powershell -ExecutionPolicy Bypass -File .\validate_metabase_env.ps1 -InstallPath "C:\metabase\app"` | `[ ]` | Output del script |
| 0.4 | PostgreSQL instalado — **PREREQUISITO DURO** | Ver detalle abajo | `[ ]` | Versión |
| 0.5 | Base `metabase_internal` creada y usuario con permisos | `psql -U postgres -c "\l"` | `[ ]` | Lista de bases |
| 0.6 | `metabase.jar` disponible para copiar | Verificar acceso al archivo fuente | `[ ]` | Ruta de origen |
| 0.7 | `nssm.exe` disponible para copiar | Verificar acceso al archivo fuente | `[ ]` | Ruta de origen |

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

**Verificar si está instalado:**
```powershell
psql --version
```

| Resultado | Estado | Acción |
|---|---|---|
| Devuelve versión | ✅ OK | Continuar a 0.5 |
| Comando no reconocido | 🔴 BLOQUEADO | Instalar PostgreSQL manualmente antes de continuar |

**Si PostgreSQL no está instalado:**
- Descargarlo desde `postgresql.org/download/windows/`
- Instalar versión 15 o 16 LTS
- Anotar el puerto (default: 5432) y la contraseña del usuario `postgres`
- Agregar `psql` al PATH durante la instalación
- Crear la base y el usuario antes de avanzar:

```powershell
psql -U postgres -c "CREATE DATABASE metabase_internal;"
```
```powershell
psql -U postgres -c "CREATE USER metabase_app WITH ENCRYPTED PASSWORD '<CLAVE>';"
```
```powershell
psql -U postgres -c "GRANT ALL PRIVILEGES ON DATABASE metabase_internal TO metabase_app;"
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

**Verificación:**
```powershell
Get-ChildItem C:\metabase
```
Evidencia esperada: 4 carpetas (`app`, `config`, `logs`, `nssm`).

---

## Fase 2 — Copiar archivos a la VM

**Manual — copiar desde la máquina del técnico o fuente de archivos.**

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
```powershell
C:\metabase\nssm\nssm.exe dump Metabase
```

| Estado esperado | 12 líneas con los parámetros configurados |
|---|---|
| Evidencia a capturar | Output completo de `nssm dump` |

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

## Registro de errores

Si algún paso falla, documentar en `docs/errores-conocidos.md` con esta información:

- Número de fase y paso (ej: Fase 5.3)
- Comando ejecutado
- Output sanitizado
- Causa probable
- Si fue resuelto o sigue pendiente

---

## Estado del checklist

| Campo | Valor |
|---|---|
| VM de prueba | Pendiente de asignar |
| Fecha de ejecución | Pendiente |
| Técnico | Pendiente |
| Resultado final | Pendiente |
| Evidencia en progress/ | Pendiente |
