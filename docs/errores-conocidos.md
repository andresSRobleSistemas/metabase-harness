# Anexo — Errores conocidos y soluciones

Registrar errores reales encontrados durante instalaciones o pruebas.

## Plantilla

```md
## ERROR-XXX - Título

### Contexto

Cliente/VM: <CLIENTE>
Feature: META-XXX
Fecha: YYYY-MM-DD

### Síntoma

Qué se observó.

### Comando ejecutado

```powershell
<comando>
```

### Error

```text
<output sanitizado>
```

### Causa probable

...

### Solución aplicada

...

### Estado

Resuelto / Pendiente / No reproducible
```

---

## ERROR-001 - Java no disponible en PATH

### Contexto

VM: limpia (Fase 1 · Actividad 2)
Feature: instalación desde cero
Fecha: 2026-05-14

### Síntoma

```
java : The term 'java' is not recognized as the name of a cmdlet...
```

### Causa probable

Java no está instalado o no fue agregado al PATH durante la instalación.

### Solución aplicada

1. Descargar Eclipse Temurin 21 LTS (.msi · Windows · x64) desde adoptium.net
2. Instalar con opciones "Add to PATH" y "Set JAVA_HOME" habilitadas
3. Abrir nueva sesión de PowerShell
4. Verificar con `java -version`

### Estado

Resuelto — OpenJDK 21.0.11 LTS (Temurin) instalado y verificado en VM limpia · 2026-05-14.

---

## ERROR-002 - metabase.jar no encontrado por falta de -InstallPath

### Contexto

Cliente/VM: server-erp-odon  
Feature: META-001  
Fecha: 2026-05-13

### Síntoma

El script reporta `OBSERVED: metabase.jar no encontrado en .\metabase.jar`.

### Comando ejecutado

```powershell
.\validate_metabase_env.ps1
```

### Causa probable

El script se ejecutó desde `C:\Users\Administrador\Desktop\scripts\` sin indicar `-InstallPath`. La validación busca el `.jar` en el directorio de trabajo actual, no en la ruta real de instalación.

### Solución aplicada

Localizar el `.jar` con:

```powershell
Get-ChildItem C:\ -Recurse -Filter "metabase.jar" -ErrorAction SilentlyContinue | Select-Object FullName
```

Luego ejecutar el script con la ruta correcta:

```powershell
.\validate_metabase_env.ps1 -InstallPath "C:\metabase\app"
```

### Estado

Resuelto — `metabase.jar` confirmado en `C:\metabase\app\metabase.jar` (server-erp-odon, 2026-05-13).

---

## ERROR-003 - Variables MB_* no visibles en sesión PowerShell

### Contexto

Cliente/VM: server-erp-odon  
Feature: META-001  
Fecha: 2026-05-13

### Síntoma

El script reporta `OBSERVED: No se encontraron variables MB_* en el entorno actual.`

### Causa probable

Las variables de entorno de Metabase pueden estar definidas en el contexto del servicio Windows (no en el entorno de usuario/sistema visible desde PowerShell interactivo).

### Solución sugerida

Verificar las propiedades del servicio o el archivo de configuración de NSSM / wrapper si se usó para instalarlo.

### Estado

Resuelto — las variables MB_* están definidas en `C:\metabase\config\metabase-env.ps1`, cargado por `start-metabase.ps1` vía dot-source. No son visibles en sesiones PowerShell interactivas porque solo existen en el proceso del servicio.

---

## ERROR-004 - Login API devuelve HTTP 401

### Contexto

Cliente/VM: server-erp-odon
Feature: META-004
Fecha: 2026-05-13

### Síntoma

```
FAIL: Login fallido. HTTP 401 Unauthorized
```

### Comando ejecutado

```powershell
powershell -ExecutionPolicy Bypass -File .\validate_metabase_login.ps1
```

### Causa probable

Credenciales incorrectas — email o contraseña no coinciden con el usuario admin configurado en Metabase durante el setup inicial.

### Solución sugerida

1. Verificar el email correcto accediendo por navegador a `http://localhost:3000`.
2. Si no se recuerda la contraseña, resetear con:

```powershell
Set-Location C:\metabase\app; & "$env:JAVA_HOME\bin\java.exe" -jar metabase.jar reset-password <EMAIL_ADMIN>
```

### Estado

Resuelto — el email correcto es admin.roble@odontomisiones.com.ar. Login exitoso HTTP 200.

---

## ERROR-005 - PATH de Java o psql no disponible en sesión PowerShell actual

### Contexto

VM: cualquier VM cliente
Feature: instalación desde cero
Fecha: 2026-05-15

### Síntoma

```
java : The term 'java' is not recognized...
psql : The term 'psql' is not recognized...
```

Ocurre aunque Java o PostgreSQL estén instalados y el PATH del sistema haya sido actualizado.

### Causa probable

Los cambios al PATH a nivel Machine (registro de Windows) no se propagan automáticamente a sesiones de PowerShell que ya estaban abiertas antes del cambio. El proceso hijo creado por `powershell -File script.ps1` tampoco propaga `$env:PATH` al proceso padre.

### Solución aplicada

**Opción A — Propagar a la sesión actual sin cerrar:**

```powershell
$env:PATH += ";C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot\bin"
```
```powershell
$env:PATH += ";C:\Program Files\PostgreSQL\18\bin"
```

**Opción B — Aplicar ambos en una línea:**

```powershell
$env:PATH += ";C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot\bin;C:\Program Files\PostgreSQL\18\bin"
```

**Opción C — Abrir nueva sesión de PowerShell** como Administrador después de haber ejecutado `fix_java_env.ps1`. La nueva sesión carga el PATH del sistema actualizado.

### Verificación post-corrección

```powershell
java -version
```
```powershell
psql --version
```

### Estado

Documentado — ocurrió en server-erp-fore durante instalación de Java 21 + PostgreSQL 18.

---

## ERROR-006 - Metabase en loop de reinicios por password incorrecta en metabase-env.ps1

### Contexto

VM: server-erp-fore
Feature: instalacion desde cero - Fase 6
Fecha: 2026-05-15

### Sintoma

Servicio en `Running` pero `/api/health` no responde. Log stdout muestra reinicios cada ~37 segundos con solo dos lineas:

```
INFO metabase.util :: Maximum memory available to JVM: 768,0 MB
INFO util.encryption :: Saved credentials encryption is DISABLED...
```

### Error (stderr)

```
Caused by: org.postgresql.util.PSQLException: FATAL: la autentificacion password fallo para el usuario "metabase_app"
```

### Causa probable

El valor de `MB_DB_PASS` en `metabase-env.ps1` no coincide con la password del usuario `metabase_app` en PostgreSQL.

### Solucion aplicada

Editar `C:\metabase\config\metabase-env.ps1` con la password correcta y reiniciar el servicio:

```powershell
Stop-Service -Name Metabase
notepad C:\metabase\config\metabase-env.ps1
Start-Service -Name Metabase
```

### Estado

Resuelto — server-erp-fore · 2026-05-15. Metabase responde HTTP 200 en /api/health.

---

## ERROR-007 - nssm dump no disponible en NSSM 2.24

### Contexto

VM: cualquier VM cliente con NSSM 2.24
Feature: instalacion desde cero - Fase 5
Fecha: 2026-05-15

### Sintoma

```
C:\metabase\nssm\nssm.exe dump Metabase
```

Devuelve el texto de ayuda general de NSSM en lugar de la configuracion del servicio.

### Causa probable

El subcomando `dump` no existe en NSSM 2.24 (2014-08-31). Puede haber sido agregado en versiones posteriores o nunca existio.

### Solucion aplicada

Verificar parametros individuales con `nssm get`:

```powershell
C:\metabase\nssm\nssm.exe get Metabase AppDirectory ; C:\metabase\nssm\nssm.exe get Metabase AppStdout ; C:\metabase\nssm\nssm.exe get Metabase AppStderr ; C:\metabase\nssm\nssm.exe get Metabase AppExit ; C:\metabase\nssm\nssm.exe get Metabase AppRotateFiles ; C:\metabase\nssm\nssm.exe get Metabase AppRotateOnline ; C:\metabase\nssm\nssm.exe get Metabase AppRotateBytes
```

### Estado

Documentado — limitacion conocida de NSSM 2.24. No afecta el funcionamiento del servicio.
