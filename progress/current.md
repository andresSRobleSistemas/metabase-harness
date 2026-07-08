# Sesión actual — Metabase Harness

## Feature actual

**META-001 — Validar entorno base para Metabase** · Estado: `done` · Cerrada: 2026-05-13

---

**META-002 — Instalar Metabase como servicio Windows** · Estado: `done`

Iniciada: 2026-05-13 · Cerrada: 2026-05-13

## Contexto

El arnés corre localmente en la máquina del técnico.
Los scripts se ejecutan manualmente en la VM del cliente.
Los outputs deben pegarse acá sanitizados.

## Decisiones tomadas

- No instalar Claude en servidores de clientes.
- Usar scripts PowerShell para validación.
- Documentar pasos exitosos en el manual.
- Documentar errores en anexo de errores conocidos.

## Evidencia

### META-001 · Ejecución 1 — 2026-05-13 15:00:11

**VM:** server-erp-odon  
**Script:** `validate_metabase_env.ps1` (sin -InstallPath)  
**Resultado final:** `PASS`

| Check | Estado | Detalle |
|---|---|---|
| Java | PASS | OpenJDK 21.0.11 LTS (Temurin) |
| Puerto 3000 | OBSERVED | En uso por PID 13372 — Metabase activo |
| Servicio | PASS | Nombre: Metabase · Estado: Running · Inicio: Automatic |
| metabase.jar | PASS | Confirmado en `C:\metabase\app\metabase.jar` (Get-ChildItem 2026-05-13) |
| Variables MB_* | OBSERVED | No visibles en sesión — posiblemente definidas en contexto del servicio (ver ERROR-003) |

### META-001 · Criterios de aceptación — verificación final

| Criterio | Cumplido |
|---|---|
| Versión de Java validada | ✅ OpenJDK 21.0.11 LTS |
| metabase.jar en ruta indicada | ✅ `C:\metabase\app\metabase.jar` |
| Puerto 3000 validado | ✅ En uso (Metabase activo) |
| Servicio Windows validado | ✅ Running · Automatic |
| Evidencia en progress/current.md | ✅ Este documento |
| Errores documentados | ✅ ERROR-002, ERROR-003 en errores-conocidos.md |

### META-002 · Evidencia — 2026-05-13

**VM:** server-erp-odon

| Check | Estado | Detalle |
|---|---|---|
| Herramienta | INFO | NSSM en `C:\metabase\nssm\nssm.exe` |
| Usuario del servicio | INFO | LocalSystem |
| Servicio | PASS | Running · Automatic |
| API /api/health | PASS | HTTP 200 · `{"status":"ok"}` |

### META-002 · Criterios de aceptación — verificación final

| Criterio | Cumplido |
|---|---|
| Servicio creado | ✅ Nombre: Metabase |
| Servicio inicia correctamente | ✅ Running · Automatic |
| Metabase responde por API | ✅ /api/health → 200 `{"status":"ok"}` |
| Procedimiento documentado en manual | ✅ docs/manual-instalacion-metabase.md §4 |

## Bloqueos

Ninguno.

### META-003 · Evidencia — 2026-05-13

**VM:** server-erp-odon · **Cliente:** Odonto Misiones · **Metabase:** v0.59.6.3

| Variable | Estado | Detalle |
|---|---|---|
| MB_DB_TYPE | PASS | postgres |
| MB_DB_HOST | PASS | localhost |
| MB_DB_PORT | PASS | 5432 |
| MB_DB_DBNAME | PASS | metabase_internal |
| MB_DB_USER | PASS | metabase_app |
| MB_DB_PASS | PASS | \<REDACTED\> |
| MB_JETTY_HOST | PASS | 0.0.0.0 |
| MB_JETTY_PORT | PASS | 3000 |
| MB_SITE_URL | PASS | http://vm_odonto.internal.roble:3000 |
| MB_PASSWORD_COMPLEXITY | PASS | strong |
| JAVA_OPTS | PASS | -Xmx768m -Xms256m |

**Archivo de config:** `C:\metabase\config\metabase-env.ps1`
**Script de arranque:** `C:\metabase\start-metabase.ps1`
**Base interna:** PostgreSQL local (no H2)

### META-003 · Criterios de aceptación — verificación final

| Criterio | Cumplido |
|---|---|
| Variables MB_DB_* documentadas | ✅ Todas presentes en metabase-env.ps1 |
| Variables MB_JETTY_* documentadas | ✅ HOST y PORT configurados |
| Puerto y URL validados | ✅ Puerto 3000 · URL interna documentada |
| Conexión a base interna | ✅ PostgreSQL local · metabase_internal |
| Plantilla documentada en manual | ✅ docs/manual-instalacion-metabase.md §5 |

## Bloqueos

Ninguno.

### META-004 · Evidencia — 2026-05-13

**VM:** server-erp-odon

| Check | Estado | Detalle |
|---|---|---|
| /api/health | PASS | HTTP 200 · `{"status":"ok"}` |
| /api/session/properties | PASS | HTTP 200 · v0.59.6.3 · setup completado |
| Login API | PASS | HTTP 200 · usuario: admin.roble@odontomisiones.com.ar |
| Error 401 previo | RESUELTO | Email incorrecto en primer intento (ver ERROR-004) |

### META-004 · Criterios de aceptación — verificación final

| Criterio | Cumplido |
|---|---|
| /api/health responde correctamente | ✅ HTTP 200 · `{"status":"ok"}` |
| Autenticación probada | ✅ Login HTTP 200 vía validate_metabase_login.ps1 |
| Evidencia registrada sanitizada | ✅ Este documento |
| Errores documentados | ✅ ERROR-004 en errores-conocidos.md |

## Bloqueos

Ninguno.

### META-005 · Evidencia — 2026-05-13

**VM:** server-erp-odon · **Base conectada:** Roble0000 (SQL Server)

| Check | Estado | Detalle |
|---|---|---|
| Conexión SQL Server | PASS | ID 2 · Roble0000 - Reportes · sqlserver |
| Consulta SQL de prueba | PASS | INFORMATION_SCHEMA.TABLES · 5 filas devueltas |
| Tablas encontradas | INFO | ACT001, ASE270, ASE700, ASE706, ASE740 |
| Templates creados | PASS | `templates/sql/` — 3 archivos |

### META-005 · Criterios de aceptación — verificación final

| Criterio | Cumplido |
|---|---|
| Estructura de templates definida | ✅ `templates/sql/` con 3 templates |
| Consulta SQL de prueba generada | ✅ INFORMATION_SCHEMA.TABLES ejecutada |
| Consulta validada en Metabase | ✅ HTTP 200 · 5 filas · motor sqlserver |
| Documentado cómo replicar | ✅ docs/manual-instalacion-metabase.md §7-§9 |

## Bloqueos

Ninguno.

---

## Fase 1 — Solidificar · Actividad 1

**Tarea:** Corrección de `validate_metabase_db_env.ps1`
**Estado:** `done`
**Fecha:** 2026-05-14

### Cambios realizados

| Archivo | Cambio |
|---|---|
| `scripts/validate_metabase_db_env.ps1` | Reescrito — acepta `-EnvFile`, carga por dot-source, valida 6 vars incluyendo MB_DB_PASS |
| `docs/verification.md` | Nueva sección "Validar configuración de base de datos" |

### Qué se corrigió

- El script anterior usaba `[Environment]::GetEnvironmentVariable()` — siempre devolvía FAIL porque las vars MB_* no están en el entorno del sistema.
- El script nuevo carga `metabase-env.ps1` por dot-source antes de leer las variables.
- MB_DB_PASS pasa de OBSERVED a requerida (FAIL si falta).
- Se agrega validación de existencia del archivo antes de cargarlo.

### Evidencia — server-erp-odon · 2026-05-14

| Variable | Estado |
|---|---|
| MB_DB_TYPE | PASS |
| MB_DB_HOST | PASS |
| MB_DB_PORT | PASS |
| MB_DB_DBNAME | PASS |
| MB_DB_USER | PASS |
| MB_DB_PASS | PASS |
| Archivo encontrado | PASS |
| **RESULTADO FINAL** | **PASS** |

## Bloqueos

Ninguno.

---

## Fase 1 — Solidificar · Actividad 2

**Tarea:** Checklist de instalación limpia + corrección de etiquetas en §4
**Estado:** `in_progress` — checklist creado, pendiente de ejecución en VM limpia
**Fecha:** 2026-05-14

### Cambios realizados

| Archivo | Cambio |
|---|---|
| `docs/checklist-instalacion-limpia.md` | Creado — 7 fases, comandos exactos, evidencia por paso |
| `docs/manual-instalacion-metabase.md §4` | Etiquetas corregidas — elimina contradicción borrador/validado |

### Cambios adicionales · 2026-05-14 (gaps del diagnóstico OBSERVADO)

| Archivo | Cambio |
|---|---|
| `docs/checklist-instalacion-limpia.md` | Fase 0 ampliada: verificación explícita de JAVA_HOME (0.2) y PostgreSQL como BLOQUEADO si no está (0.4) |
| `docs/manual-instalacion-metabase.md §4` | Prerequisitos actualizados: JAVA_HOME y PostgreSQL explícitos |

**Decisión registrada:** PostgreSQL es prerequisito duro, no parte del instalador automatizado.

### Cambios adicionales · 2026-05-14 (validación PostgreSQL mejorada)

| Archivo | Cambio |
|---|---|
| `scripts/validate_metabase_env.ps1` | Nueva sección [2] con detección de servicio postgresql*, puerto 5432 y psql.exe. Secciones renumeradas [3]-[6]. Em dashes reemplazados por guiones ASCII (fix encoding CP1252 en Windows). |
| `docs/checklist-instalacion-limpia.md` | Fase 0.4 actualizada: reemplaza `psql --version` por referencia a sección [2] del script con tabla de interpretación. |

### Evidencia — Fase 0-A · server-erp-fore · 2026-05-26

**Script:** `validate_vm_prerequisites.ps1 -SqlHost "sql.internal.roble" -SqlPort 1440`

| Check | Estado | Detalle |
|---|---|---|
| A.1 Permisos admin | PASS | Sesion con permisos de administrador local |
| A.2 Windows Server | PASS | Windows Server 2019 Datacenter (build 17763) |
| A.3 RAM libre | PASS | 5.7 GB libres |
| A.4 Disco C: libre | PASS | 144.7 GB libres |
| A.5 SQL Server | PASS | sql.internal.roble:1440 accesible |
| A.6 Puerto 3000 | INFO | Confirmacion manual requerida |
| **RESULTADO** | **PASS** | |

### Evidencia — server-erp-fore · 2026-05-14 — Fase 0 del checklist

**VM:** server-erp-fore · **Estado:** VM limpia

| Paso | Check | Estado | Detalle |
|---|---|---|---|
| 0.1 | Java en PATH | PASS | OpenJDK 21.0.11 LTS (Temurin) |
| 0.2 | JAVA_HOME definido | PASS | Definido + java.exe existe en ruta |
| 0.3/0.4 | validate_metabase_env.ps1 (sección [2]) | OBSERVED | PostgreSQL no instalado — esperado en VM limpia |
| [2] | Servicio postgresql* | OBSERVED | No detectado — esperado |
| [2] | Puerto 5432 | OBSERVED | No responde — esperado |
| [2] | psql.exe | OBSERVED | No encontrado — esperado |
| [3] | Puerto 3000 | PASS | Disponible |
| [4] | Servicio Metabase | OBSERVED | No instalado aún — esperado |
| [5] | metabase.jar | OBSERVED | No copiado aún — esperado |
| [6] | Variables MB_* | OBSERVED | No definidas aún — esperado |
| **RESULTADO** | | **OBSERVED** | Correcto para VM limpia |

**Nota cosmética:** caracteres con tilde (`ó`, `ú`, `á`) muestran garbled text en consola Windows — no afecta la lógica del script.

**Decisión:** PostgreSQL será instalado antes de Fase 3 y Fase 5. Fases 1 y 2 se pueden ejecutar sin él.

### Evidencia — Fase 1 · server-erp-fore · 2026-05-14

| Carpeta | Estado |
|---|---|
| `C:\metabase\app` | `[OK]` — creada 17:31 |
| `C:\metabase\backup` | `[OK]` — creada post-corrección |
| `C:\metabase\config` | `[OK]` — creada 17:31 |
| `C:\metabase\logs` | `[OK]` — creada 17:31 |
| `C:\metabase\nssm` | `[OK]` — creada 17:32 |
| **Verificacion Get-ChildItem** | `[OK]` — 5 carpetas presentes |

### Evidencia — Fase 2 · server-erp-fore · 2026-05-14

**Metodo de copia:** manual via RustDesk desde server-erp-prue
**Origen:** `\\server-erp-prue\C$\metabase\`

| Archivo | Destino | Tamano | Fecha origen | Estado |
|---|---|---|---|---|
| `metabase.jar` | `C:\metabase\app\metabase.jar` | 554.266.499 bytes (~529 MB) | 11/04/2026 10:01 | `[OK]` |
| `nssm.exe` | `C:\metabase\nssm\nssm.exe` | 323,5 KB | 11/04/2026 10:34 | `[OK]` |

**Plugins en origen:** pendiente de verificar en server-erp-prue.
**Scripts:** ya presentes en `Desktop\scripts\` — paso 2.3 `[OK]`.

### Evidencia — Prerequisitos completados · server-erp-fore · 2026-05-15

| Check | Estado | Detalle |
|---|---|---|
| Java 21 | PASS | OpenJDK 21.0.11 LTS (Temurin) |
| JAVA_HOME | PASS | `C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot` |
| PostgreSQL 18 | PASS | Servicio `postgresql-x64-18` Running |
| Puerto 5432 | PASS | Escuchando en localhost |
| psql en PATH | OBSERVED | Encontrado en `C:\Program Files\PostgreSQL\18\bin\psql.exe` — se agrega en nuevas sesiones |
| Base `metabase_internal` | PASS | Creada con privilegios `CTc` para `metabase_app` |
| Usuario `metabase_app` | PASS | Creado con password — contraseña gestionada fuera del repo |
| metabase.jar | PASS | `C:\metabase\app\metabase.jar` (529 MB) |
| Puerto 3000 | PASS | Disponible |
| **validate_metabase_env.ps1** | **OBSERVED** | Esperado — servicio y config aun no instalados |

**Incidencias resueltas:**
- ERROR-005: Java y psql no en PATH en sesiones previas al cambio — resuelto con `fix_java_env.ps1`
- PATH activado a nivel Machine para Java y psql

### Evidencia — Fase 3 · server-erp-fore · 2026-05-15

**Archivo:** `C:\metabase\config\metabase-env.ps1`
**Script de validacion:** `validate_metabase_db_env.ps1`

| Variable | Estado |
|---|---|
| Archivo encontrado | PASS |
| MB_DB_TYPE | PASS |
| MB_DB_HOST | PASS |
| MB_DB_PORT | PASS |
| MB_DB_DBNAME | PASS |
| MB_DB_USER | PASS |
| MB_DB_PASS | PASS |
| **RESULTADO FINAL** | **PASS** |

### Evidencia — Fase 4 · server-erp-fore · 2026-05-15

| Check | Estado | Detalle |
|---|---|---|
| Archivo existe | PASS | `C:\metabase\start-metabase.ps1` · 168 bytes · 14:38 |
| Contenido correcto | PASS | dot-source + Set-Location + java -jar |

### Evidencia — Fase 5 · server-erp-fore · 2026-05-15

| Parametro | Valor | Estado |
|---|---|---|
| nssm.exe | presente | PASS |
| Servicio instalado | `Service "Metabase" installed successfully!` | PASS |
| AppDirectory | `C:\metabase\app` | PASS |
| AppStdout | `C:\metabase\logs\metabase-stdout.log` | PASS |
| AppStderr | `C:\metabase\logs\metabase-stderr.log` | PASS |
| AppExit Default | Restart | PASS |
| AppRotateFiles | 1 | PASS |
| AppRotateOnline | 1 | PASS |
| AppRotateBytes | 10485760 (10 MB) | PASS |
| Get-Service | Running · Automatic | PASS |

**Nota:** `nssm dump` no disponible en NSSM 2.24 — verificacion via `nssm get`. Ver ERROR-007.

### Evidencia — Fase 6 · server-erp-fore · 2026-05-15

| Check | Estado | Detalle |
|---|---|---|
| Start-Service | PASS | Running |
| /api/health | PASS | HTTP 200 · `{"status":"ok"}` |

**Incidencia resuelta:** ERROR-006 — password incorrecta en `metabase-env.ps1` → loop de reinicios. Resuelto corrigiendo `MB_DB_PASS`.

### Evidencia — Fase 7 · server-erp-fore · 2026-05-15

**Script:** `validate_metabase_env.ps1 -InstallPath "C:\metabase\app"`

| Seccion | Check | Estado |
|---|---|---|
| [1] | Java 21.0.11 LTS (Temurin) | PASS |
| [2] | Servicio postgresql-x64-18 | PASS |
| [2] | Puerto 5432 | PASS |
| [2] | psql.exe en PATH | OBSERVED (encontrado, no en PATH de sesion) |
| [3] | Puerto 3000 en uso | OBSERVED (Metabase activo — esperado) |
| [4] | Servicio Metabase Running | PASS |
| [5] | metabase.jar en C:\metabase\app | PASS |
| [6] | Variables MB_* | OBSERVED (solo en contexto del servicio — esperado) |
| **RESULTADO** | | **OBSERVED** |

### Evidencia — Fase 8 + Conexion SQL Server · server-erp-fore · 2026-05-15

| Check | Estado | Detalle |
|---|---|---|
| Wizard completado | PASS | Usuario admin institucional creado |
| Usuario SQL Server | INFO | INFORMES ya existia — Fase 9 del checklist no aplicable |
| Conexion SQL Server | PASS | Nombre: Roble0003 - Reportes · Motor: sqlserver |
| Host SQL Server | INFO | sql.internal.roble |
| Puerto SQL Server | INFO | 1440 — parametro por cliente, no valor fijo global |
| Base conectada | INFO | Roble0003 |
| Usuario de conexion | INFO | INFORMES |
| Prueba de conexion | PASS | Exitosa desde Metabase |

**Nota:** credenciales no registradas en este documento.

> **FUTURE_AUTOMATION — META-008:** alta de conexion SQL Server via API. Ver `feature_list.json`.

---

## Estado de la instalacion

**COMPLETA** — server-erp-fore / Forestal · 2026-05-15

Fases completadas: 0-10, 12-13. Fase 11 bloqueada — repo metabase-template no disponible aun.

### Evidencia — Fase 12 · server-erp-fore · 2026-05-15

| # | Script | Resultado |
|---|---|---|
| 12.1 | validate_metabase_env.ps1 | OBSERVED (esperado — Metabase activo) |
| 12.2 | validate_metabase_service.ps1 | PASS |
| 12.3 | validate_metabase_api.ps1 | PASS · HTTP 200 · `{"status":"ok"}` |
| 12.4 | validate_metabase_login.ps1 | PASS · HTTP 200 |
| 12.5 | validate_metabase_databases.ps1 | PASS · Roble0003 - Reportes (ID 2) · sqlserver |
| 12.6 | validate_metabase_query.ps1 -DatabaseId 2 | PASS · 5 filas · ACT001, ASE270, ASE700, ASE706, ASE740 |

### Validaciones pendientes antes de cerrar

- [x] Revisor valida evidencia de Fases 0-8.
- [ ] Fase 11: import de configuracion semantica del template — BLOQUEADA (repo no disponible).
- [x] Fase 12: smoke tests completos — PASS.
- [x] Fase 13: backup inicial — completado 2026-05-15.
- [x] Actualizar ficha-parametrizacion-cliente.md con estado "Activo".
- [x] Commit final con evidencia completa.

### Evidencia — META-007 · server-erp-fore · 2026-05-26

**Script:** `generate_metabase_config.ps1 -DryRun`

| Check | Estado |
|---|---|
| Script ejecuta sin errores | PASS |
| Defaults aplicados (puerto, host, DB, usuario) | PASS |
| MB_DB_PASS mostrada como `<REDACTED>` | PASS |
| Ningun archivo escrito en -DryRun | PASS |
| Contenido generado correcto | PASS |

**Fix aplicado:** em dash en linea 128 reemplazado por ` - ` (encoding CP1252).

### Evidencia — META-009 DryRun · server-erp-fore · 2026-05-26

**Script:** `install_metabase_service.ps1 -DryRun`

| Check | Estado |
|---|---|
| Script ejecuta sin errores | PASS |
| Carpetas mostradas como DRYRUN | PASS |
| metabase-env.ps1 generado con REDACTED | PASS |
| start-metabase.ps1 mostrado como DRYRUN | PASS |
| Servicio NSSM mostrado como DRYRUN | PASS |
| Ningun archivo escrito ni servicio instalado | PASS |

---

### Evidencia — META-008 DryRun · server-erp-fore · 2026-05-26

**Script:** `connect_metabase_sqlserver.ps1 -DryRun`

| Check | Estado |
|---|---|
| Script ejecuta sin errores | PASS |
| Solicita host, puerto, DbName, usuario interactivamente | PASS |
| Defaults visibles en brackets | PASS |
| DRYRUN muestra conexion que se crearia | PASS |
| No realiza login ni crea conexion en Metabase | PASS |

---

### Evidencia — META-010 DryRun · server-erp-fore · 2026-05-26

**Script:** `update_vm_scripts.ps1 -DestPath C:\metabase\scripts -DryRun`
**VM:** server-erp-fore · **Origen:** `C:\Users\administrador\Desktop\scripts`

| Check | Estado | Detalle |
|---|---|---|
| Script ejecuta sin errores | PASS | |
| Carpeta destino detectada como nueva | PASS | `C:\metabase\scripts` no existe aun |
| Scripts encontrados en origen | PASS | 14 archivos .ps1 |
| Todos marcados como DRYRUN [NUEVO] | PASS | Primera vez en esta VM |
| Ningun archivo copiado en -DryRun | PASS | |

**Scripts detectados:** connect_metabase_sqlserver.ps1, fix_java_env.ps1, generate_metabase_config.ps1, install_metabase_service.ps1, new_client_progress.ps1, update_vm_scripts.ps1, validate_metabase_api.ps1, validate_metabase_databases.ps1, validate_metabase_db_env.ps1, validate_metabase_env.ps1, validate_metabase_login.ps1, validate_metabase_query.ps1, validate_metabase_service.ps1, validate_vm_prerequisites.ps1

---

### Evidencia — META-010 Ejecucion real · server-erp-fore · 2026-05-26

**Script:** `update_vm_scripts.ps1 -DestPath C:\metabase\scripts`
**VM:** server-erp-fore · **Origen:** `C:\Users\administrador\Desktop\scripts`

| Check | Estado | Detalle |
|---|---|---|
| Script ejecuta sin errores | PASS | |
| Scripts encontrados en origen | PASS | 14 archivos .ps1 |
| Todos en SKIP [OK] | PASS | Carpeta destino ya existia con scripts actualizados |
| Nuevos copiados | 0 | Ya estaban presentes |
| Sin cambios | 14 | Timestamps iguales o mas nuevos en destino |
| RESULTADO FINAL | **PASS** | `C:\metabase\scripts` confirmada con 14 scripts |

**Nota:** La carpeta `C:\metabase\scripts` ya existia con los scripts actualizados al momento de la ejecucion. El script valido el estado correctamente sin sobreescribir.

---

### Evidencia — META-011 DryRun · server-erp-fore · 2026-05-26

**Script:** `run_smoke_tests.ps1 -DryRun`

| Check | Estado |
|---|---|
| Script ejecuta sin errores | PASS |
| 6 checks listados correctamente | PASS |
| URL y DB ID resueltos desde defaults | PASS |
| No pide credenciales en DryRun | PASS |

---

### Evidencia — META-011 Ejecucion real · server-erp-fore · 2026-05-26

**Script:** `run_smoke_tests.ps1` (defaults: BaseUrl=http://localhost:3000, DatabaseId=2)

| # | Check | Estado | Detalle |
|---|---|---|---|
| 1 | Servicio Metabase | PASS | Running - StartType: Automatic |
| 2 | metabase.jar | PASS | 529 MB en C:\metabase\app\metabase.jar |
| 3 | /api/health | PASS | HTTP 200 - status: ok |
| 4 | Login API | PASS | HTTP 200 - token obtenido |
| 5 | Bases de datos | PASS | 2 bases: Roble0003 - Reportes, Sample Database |
| 6 | Consulta SQL (DB 2) | PASS | 5 filas devueltas |

**RESULTADO FINAL: PASS (6/6)**

---

### Evidencia — META-012 DryRun · server-erp-fore · 2026-05-26

**Script:** `install_metabase.ps1 -DryRun`

| Check | Estado | Detalle |
|---|---|---|
| Script ejecuta sin errores | PASS | |
| Fases 0, 1-5, 6 listadas correctamente | PASS | |
| Defaults correctos (SqlHost, puertos, DB) | PASS | sql.internal.roble:1433 / postgres:5432 |
| ClientName y SiteUrl marcados como solicitara | PASS | Esperado — son por cliente |
| No ejecuta ni pide credenciales en DryRun | PASS | |

---

---

## META-013 - Aplicar template semantico

**Feature:** META-013 · Estado: `ready`
**Script:** `scripts/apply_template.ps1`
**Fecha creacion:** 2026-05-26

### Diseno

Script PowerShell que corre desde **server-erp-prue** (maquina de operacion del template).
Activa el venv Python de `C:\repos\metabase-template` y ejecuta `bootstrap_template.py`
apuntando al Metabase del cliente nuevo.

**Flujo:**
1. git pull en C:\repos\metabase-template (manual, previo)
2. `apply_template.ps1 -MetabaseUrl <url> -MetabaseUser <email> -DbName <nombre>`
3. Prompt de password (SecureString, una sola vez)
4. Verificacion /api/health del cliente
5. Ejecucion bootstrap_template.py con 4 CSVs
6. Resumen PASS/FAIL

**Parametros clave del bootstrap_template.py:**

| Param | Descripcion |
|---|---|
| --url | URL del Metabase cliente |
| --user | Email admin Metabase |
| --password | Password admin (no se loguea) |
| --db-name | Nombre exacto de la base en Metabase |
| --source-dir | Ruta a source/ con los 4 CSVs |

**CSVs que aplica:**

| CSV | Columnas |
|---|---|
| tablas.csv | tabla_db, display_name, descripcion, categoria, visible |
| campos.csv | tabla_db, campo_db, display_name, descripcion, tipo_semantico, formato |
| relaciones.csv | tabla_origen, campo_origen, tabla_destino, campo_destino |
| remappings.csv | tabla_db, campo_db, valor_crudo, valor_legible |

**Prerequisitos de conectividad desde server-erp-prue:**
- TCP abierto hacia URL del Metabase cliente (puerto 3000 o el configurado)
- Credenciales admin del Metabase cliente
- git pull ejecutado en C:\repos\metabase-template

### Evidencia — META-013 DryRun · server-erp-prue · 2026-05-26

**Script:** `apply_template.ps1 -DryRun`

| Check | Estado |
|---|---|
| Script ejecuta sin errores | PASS |
| Equipo correcto (server-erp-prue) | PASS |
| Rutas venv y script mostradas correctamente | PASS |
| SourceDir default correcto | PASS |
| Todos los params marcados como solicitara | PASS |
| No pide credenciales en DryRun | PASS |

### Bloqueo — java export requiere Enterprise

**Fecha:** 2026-05-26

Error al ejecutar export_template.ps1 en server-erp-prue:
`The 'v2-dump!' command is only available in Metabase Enterprise Edition.`

Metabase v0.59.6.3 es la edicion open source (v0.x). El comando `java export/import` es exclusivo de v1.x (Enterprise/Pro, pago).

**Resolucion:** cambio de enfoque a Opcion B revisada — PowerShell local en VM cliente.
Scripts export_template.ps1 e import_template_local.ps1 quedan en el repo con nota de restriccion.

### Script de reemplazo: apply_template_local.ps1

Nuevo script PowerShell que:
- Corre en la VM cliente contra localhost:3000
- Lee los 4 CSVs del repo clonado
- Llama a la API de Metabase via Invoke-RestMethod
- No requiere Python ni conectividad TCP entre VMs
- Compatible con Metabase OSS v0.x

### Pendiente

- DryRun de apply_template_local.ps1 en server-erp-fore
- Ejecucion real en server-erp-fore para cerrar Fase 11
- git clone de metabase-template en server-erp-fore (prerequisito)

---

---

## META-013 - Redefinicion (flujo nativo export/import via GitHub)

**Fecha:** 2026-05-26

Flujo correcto confirmado por el usuario:
- server-erp-prue: export_template.ps1 -> java export -> git push
- VM cliente: git pull -> import_template_local.ps1 -> java import local

Scripts creados: export_template.ps1, import_template_local.ps1
apply_template.ps1 queda como herramienta alternativa (API remota, no Fase 11).

### Evidencia — META-013 export_template DryRun · server-erp-prue · 2026-05-26

**Script:** `export_template.ps1 -DryRun`

| Check | Estado |
|---|---|
| Script ejecuta sin errores | PASS |
| Rutas jar, envfile y export correctas | PASS |
| Plan de 5 pasos mostrado correctamente | PASS |
| Proximos pasos git mostrados | PASS |
| No detiene ni exporta en DryRun | PASS |

### Pendiente

- Ejecucion real de export_template.ps1 en server-erp-prue (genera export/)
- git push del export/ al repo
- DryRun de import_template_local.ps1 en server-erp-fore
- Ejecucion real de import_template_local.ps1 en server-erp-fore

---

---

### Evidencia — META-014 Ejecucion real · server-erp-fore · 2026-05-26

**Script:** `install_java.ps1` (sin parametros)

| Check | Estado | Detalle |
|---|---|---|
| Java 21 detectado en PATH | PASS | openjdk version "21.0.11" 2026-04-21 LTS |
| JAVA_HOME presente | PASS | C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot |
| Sin descarga ni reinstalacion | PASS | Idempotencia correcta |

**RESULTADO FINAL: PASS (ya instalado)**

### Evidencia — META-014 VM limpia · server-erp-carp · 2026-05-26

**Script:** `install_java.ps1` (sin parametros)

| Check | Estado | Detalle |
|---|---|---|
| Java no encontrado en PATH | INFO | Flujo de instalacion iniciado |
| API Adoptium consultada | PASS | OpenJDK21U-jdk_x64_windows_hotspot_21.0.11_10.msi |
| Descarga MSI | PASS | 171 MB |
| Instalacion silenciosa | PASS | msiexec exit 0 |
| java -version | PASS | openjdk version "21.0.11" 2026-04-21 LTS |
| JAVA_HOME | PASS | C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot\ |
| MSI eliminado | PASS | C:\Temp limpio |

**RESULTADO FINAL: PASS**

---

---

### Evidencia — META-015 DryRun · server-erp-carp · 2026-05-27

**Script:** `install_postgres.ps1 -DryRun`

| Check | Estado |
|---|---|
| PostgreSQL no detectado | INFO |
| Plan de 10 pasos mostrado | PASS |
| URL correcta visible | PASS |
| No descarga ni instala en DryRun | PASS |

### Evidencia — META-015 Ejecucion real · server-erp-carp · 2026-05-27

**Script:** `install_postgres.ps1` (defaults: port 5432, BD metabase_internal, user metabase_app)

| Check | Estado | Detalle |
|---|---|---|
| URL verificada | PASS | https://get.enterprisedb.com/postgresql/postgresql-18.2-1-windows-x64.exe |
| Descarga | PASS | 354 MB |
| Instalacion silenciosa | PASS | msiexec exit 0 |
| Servicio postgresql-x64-18 | PASS | Running en intento 1 |
| psql.exe detectado | PASS | C:\Program Files\PostgreSQL\18\pgAdmin 4\runtime\psql.exe |
| BD metabase_internal | PASS | Creada |
| Usuario metabase_app | PASS | Creado |
| Permisos GRANT ALL | PASS | Otorgados |
| Conexion metabase_app | PASS | Exitosa |
| Instalador eliminado | PASS | C:\Temp limpio |

**RESULTADO FINAL: PASS**

Nota: psql.exe detectado desde la ruta de pgAdmin (funcional). La ruta canonica es C:\Program Files\PostgreSQL\18\bin\psql.exe.

---

---

## Instalacion server-erp-carp (Carpal) - 2026-06-08

### Evidencia - META-012 Ejecucion real - server-erp-carp - 2026-06-08

**Script:** `install_metabase.ps1 -ClientName "Carpal" -SiteUrl "http://server-erp-carp:3000" -SqlHost "sql.internal.roble" -SqlPort 1441`

| Fase | Estado | Detalle |
|---|---|---|
| Java 21 | PASS | Ya instalado (META-014) |
| PostgreSQL 18 | PASS | Ya instalado (META-015) |
| FASE 0 prereqs | PASS | |
| FASE 1-5 servicio | PASS | Servicio Metabase instalado |
| FASE 6 arranque | FAIL inicial | permission denied for schema public (ERROR-PG-001) |

**Incidencia ERROR-PG-001:** PostgreSQL 18 no otorga permisos sobre schema public por defecto (cambio desde PG 15). Metabase no podia crear sus tablas internas.

**Fix aplicado:** `fix_postgres_schema.ps1` - GRANT ALL ON SCHEMA public TO metabase_app

| Check | Estado | Detalle |
|---|---|---|
| GRANT schema public | PASS | Aplicado via fix_postgres_schema.ps1 |
| Servicio Metabase | PASS | Running |
| /api/health | PASS | Respondio en intento 5 (25 seg) |

**RESULTADO FINAL: PASS**

**Correctivo permanente:** install_postgres.ps1 actualizado con GRANT ON SCHEMA public para futuras instalaciones.

### Evidencia - Fase 10 - server-erp-carp - 2026-06-08

**Script:** `connect_metabase_sqlserver.ps1 -MetabaseUrl http://localhost:3000 -SqlHost sql.internal.roble -SqlPort 1441`

| Check | Estado | Detalle |
|---|---|---|
| Conexion creada | PASS | ID 2 - Roble0000 - Reportes - sqlserver |
| Consulta de validacion | PASS | 5 filas - ACT001, ASE270, ASE700, ASE706, ASE740 |

### Evidencia - Fase 12 smoke tests - server-erp-carp - 2026-06-08

**Script:** `run_smoke_tests.ps1 -DatabaseId 2`

| # | Check | Estado |
|---|---|---|
| 1 | Servicio Metabase | PASS |
| 2 | metabase.jar | PASS |
| 3 | /api/health | PASS |
| 4 | Login API | PASS |
| 5 | Bases de datos | PASS |
| 6 | Consulta SQL (DB 2) | PASS |

**RESULTADO FINAL: PASS (6/6)**

### Estado instalacion server-erp-carp

**COMPLETA** - 2026-06-08

| Fase | Estado |
|---|---|
| Java 21 | PASS |
| PostgreSQL 18 | PASS |
| Fases 0-6 (servicio) | PASS |
| Fase 8 (wizard) | PASS |
| Fase 10 (SQL Server) | PASS |
| Fase 11 (template) | PENDIENTE |
| Fase 12 (smoke tests) | PASS 6/6 |

---

---

## Etapa 3 - Bootstrap y config de cliente

### Evidencia - META-018 generate_client_config.ps1 - server-erp-carp - 2026-06-08

| Check | Estado | Detalle |
|---|---|---|
| Script ejecuta sin errores | PASS | |
| 5 secciones completadas interactivamente | PASS | |
| JSON generado correctamente | PASS | |
| Guardado en C:\metabase\config\client-config.json | PASS | |
| AVISO passwords excluidas visible | PASS | |

**Nota:** hostname ingresado como server-erp-carpal (error tipeo). Corregir en el JSON antes de ejecucion real.

### Evidencia - META-016 bootstrap.ps1 DryRun - server-erp-carp - 2026-06-08

**Comando:** `bootstrap.ps1 -ConfigFile C:\metabase\config\client-config.json -DryRun`

| Check | Estado | Detalle |
|---|---|---|
| Lee client-config.json correctamente | PASS | Carpal S.A. / carpal |
| Muestra resumen de cliente y conexiones | PASS | |
| 6 fases listadas con parametros correctos | PASS | |
| Params SQL Server correctos | PASS | sql.internal.roble:1441 / Roble0000 |
| Params PostgreSQL correctos | PASS | localhost:5432 / metabase_internal |
| Admin email en fases 4 y 5 | PASS | admin.roble@carpal.com.ar |
| Lista de passwords interactivas mostrada | PASS | 4 passwords documentadas |

**RESULTADO: DRYRUN PASS**

**Pendiente:** ejecucion real en proxima VM limpia de cliente nuevo.
**Fix pendiente en JSON:** corregir hostname server-erp-carpal -> server-erp-carp y URL correspondiente.

---

---

## Instalacion server-erp-newt (Madedera Newton) - 2026-06-09

### Evidencia - META-016 bootstrap.ps1 Ejecucion real - server-erp-newt - 2026-06-09

**Comando:** `bootstrap.ps1 -ConfigFile C:\metabase\config\client-config.json -ScriptsPath C:\Users\administrador\Desktop\scripts`

| Fase | Estado | Detalle |
|---|---|---|
| FASE 1 - Java 21 | SKIP | Ya instalado - auto-detectado |
| FASE 2 - PostgreSQL 18 | SKIP | Ya instalado y activo - auto-detectado |
| FASE 3 - Metabase | SKIP | Ya instalado y activo - auto-detectado |
| Version check | PASS | v0.59.6.3 verificada |
| FASE 4 - Wizard | PASS | admin.roble@newton.com.ar creado |
| FASE 5 - SQL Server | PASS | ID 2 - Roble0000 - Reportes - sqlserver |
| Consulta validacion | PASS | 5 filas - ACT001, ASE270, ASE700, ASE706, ASE740 |
| FASE 6 - Smoke tests | PASS | 6/6 |

**RESULTADO FINAL: BOOTSTRAP COMPLETADO - PASS**

**Incidencias resueltas durante la instalacion:**

| Error | Causa | Fix |
|---|---|---|
| SQL Server no alcanzable | Host incorrecto en config (sql.internal.roble) | Corregido a sql_2.internal.roble en client-config.json |
| Version check FAIL | Comparacion `v0.59.6.3` vs `0.59.6.3` | Fix TrimStart('v') en install_metabase.ps1 |
| Bootstrap no idempotente | No detectaba fases ya instaladas | Reescritura con auto-deteccion en Fases 1-3 |
| Usuario INFORMES inexistente | No habia script de creacion | Creado manualmente en SSMS - pendiente META-019 |

### Estado instalacion server-erp-newt

**COMPLETA** - 2026-06-09

| Fase | Estado |
|---|---|
| Java 21 | PASS |
| PostgreSQL 18 | PASS |
| Fases 0-6 (servicio) | PASS |
| Fase 8 (wizard) | PASS |
| Fase 10 (SQL Server) | PASS |
| Fase 11 (template) | PENDIENTE |
| Fase 12 (smoke tests) | PASS 6/6 |

---

---

## Instalacion server-erp-isis (Isischu S.R.L.) - 2026-06-09

### Evidencia - META-016 bootstrap.ps1 Ejecucion real - server-erp-isis - 2026-06-09

**Comando:** `bootstrap.ps1 -ConfigFile C:\metabase\config\client-config.json -ScriptsPath C:\Users\administrador\Desktop\scripts`

| Fase | Estado | Detalle |
|---|---|---|
| FASE 1 - Java 21 | SKIP | Ya instalado - auto-detectado |
| FASE 2 - PostgreSQL 18 | SKIP | Ya instalado y activo - auto-detectado |
| FASE 3 - Metabase | SKIP | Ya instalado y activo - auto-detectado |
| Version check | PASS | v0.59.6.3 verificada |
| FASE 4 - Wizard | PASS | admin.roble@isischu.com.ar creado |
| FASE 5 - Usuario SQL Server | PASS (parcial) | Login INFORMES creado; schema 'reportes' no existe en Roble0000 - WARN (GRANT diferido) |
| FASE 6 - Conexion SQL Server | PASS | Roble0000 - Reportes conectado |
| FASE 7 - Smoke tests | PASS | 6/6 |

**RESULTADO FINAL: BOOTSTRAP COMPLETADO - PASS**

**Nota:** El schema 'reportes' no existe en la instancia de Isischu. El usuario INFORMES fue creado correctamente. El GRANT SELECT se debe ejecutar cuando el schema sea creado.

**Incidencias resueltas:**

| Error | Causa | Fix |
|---|---|---|
| FAIL en FASE 5 por schema inexistente | Schema 'reportes' no creado en Roble0000 de Isischu | setup_sqlserver_user.ps1: WARN en lugar de FAIL cuando schema no existe |
| Carpetas C:\metabase\ inexistentes en VM limpia | bootstrap no creaba carpetas en -DryRun | Movida creacion de carpetas ANTES del check DryRun |

### Estado instalacion server-erp-isis

**COMPLETA** - 2026-06-09

| Fase | Estado |
|---|---|
| Java 21 | PASS |
| PostgreSQL 18 | PASS |
| Fases 0-6 (servicio) | PASS |
| Wizard | PASS |
| SQL Server | PASS (usuario creado; GRANT pendiente hasta que exista schema) |
| Smoke tests | PASS 6/6 |
| Template semantico | PENDIENTE |

---

---

---

## Instalacion server-erp-grub (Grupo Gruber) - 2026-06-09

### Evidencia - META-016 bootstrap.ps1 Ejecucion real - server-erp-grub - 2026-06-09

**Comando:** `bootstrap.ps1 -ConfigFile ... -ScriptsPath ... -SkipJava -SkipPostgres -SkipMetabase` (continuacion tras fix de passwords)

| Fase | Estado | Detalle |
|---|---|---|
| FASE 1 - Java 21 | SKIP | -SkipJava |
| FASE 2 - PostgreSQL 18 | SKIP | -SkipPostgres |
| FASE 3 - Metabase | SKIP | -SkipMetabase |
| FASE 4 - Wizard | PASS | admin.roble@gruber.com.ar creado |
| FASE 5 - Usuario SQL Server | PASS | Login INFORMES creado en sql.internal.roble:1433 / Roble0000 |
| FASE 6 - Conexion SQL Server | PASS | Roble0000 - Reportes conectado |
| FASE 7 - Smoke tests | PASS | 6/6 |

**RESULTADO FINAL: BOOTSTRAP COMPLETADO - PASS**

**Incidencias resueltas:**

| Error | Causa | Fix |
|---|---|---|
| Metabase no arranca (auth failed metabase_app) | Passwords distintas en Fase 2 y Fase 3 | fix_postgres_passwords.ps1: trust temporal + reset via psql |
| fix_postgres_passwords v1: PostgreSQL no levantaba | Set-Content escribia UTF-8 con BOM | Reemplazado por [System.IO.File]::WriteAllText (sin BOM) |

### Estado instalacion server-erp-grub

**COMPLETA** - 2026-06-09

| Fase | Estado |
|---|---|
| Java 21 | PASS |
| PostgreSQL 18 | PASS |
| Servicio Metabase | PASS |
| Wizard | PASS |
| SQL Server | PASS |
| Smoke tests | PASS 6/6 |
| Template semantico | PENDIENTE |

---

---

## Instalacion server-erp-norf (Norfor S.A.) - 2026-06-09

### Evidencia - META-016 bootstrap.ps1 Ejecucion real - server-erp-norf - 2026-06-09

| Fase | Estado | Detalle |
|---|---|---|
| FASE 1 - Java 21 | PASS | Instalado desde Adoptium API |
| FASE 2 - PostgreSQL 18 | PASS | Instalado, BD y usuario creados |
| FASE 3 - Metabase | PASS | Servicio instalado y activo (RAM baja - WARN, no FAIL) |
| FASE 4 - Wizard | PASS | admin.roble@norfor.com.ar creado |
| FASE 5 - Usuario SQL Server | PASS (parcial) | Login INFORMES creado; schema 'reportes' no existe - WARN |
| FASE 6 - Conexion SQL Server | PASS | Roble0000 - Reportes conectado (puerto 1442) |
| FASE 7 - Smoke tests | PASS | 6/6 |

**RESULTADO FINAL: BOOTSTRAP COMPLETADO - PASS**

**Post-instalacion:** schema 'reportes' no existe en sql.internal.roble:1442. Se otorgo db_datareader a INFORMES para acceso de solo lectura a todas las tablas. Restringir a SCHEMA::reportes cuando las vistas de reporte sean creadas.

**Incidencias resueltas:**

| Error | Causa | Fix |
|---|---|---|
| RAM libre 0.4 GB - prereq FAIL | VM en produccion con servicios activos | validate_vm_prerequisites.ps1: RAM baja = WARN (no FAIL) |
| Path corrupto en .bat (-DryRun pegado al path) | %~dp0 termina en \ y escapa la comilla | run_bootstrap.bat: strip trailing backslash con set BASEDIR |
| Schema 'reportes' inexistente | No creado aun en esa instancia SQL | setup_sqlserver_user.ps1: flag -GrantDbDataReader (db_datareader) |

### Estado instalacion server-erp-norf

**COMPLETA** - 2026-06-09

| Fase | Estado |
|---|---|
| Java 21 | PASS |
| PostgreSQL 18 | PASS |
| Servicio Metabase | PASS |
| Wizard | PASS |
| SQL Server (db_datareader) | PASS |
| Smoke tests | PASS 6/6 |
| Template semantico | PENDIENTE |
| Restringir a schema reportes | PENDIENTE (cuando existan vistas) |

---

## Dashboard FSC Norfor - Brief + validacion de despliegue de vistas - 2026-07-03

**Rama:** exec/NORFOR-FSC-dashboard
**Brief:** clients/norfor/DASHBOARD_FSC_BRIEF_OPUS.md (creado, revisado en modo reviewer, correcciones aplicadas - estado PASS)
**Fuente canonica:** /home/equipo/repos/dashboards_fsc_suite/ (corte 2026-07-01, 12 vistas + 7 mockups + 2 specs formales)

### Evidencia - Validacion SSMS seccion 9.1 del brief - 2026-07-03

**Query:** seccion 9.1 del brief, ejecutada en SSMS contra la instancia SQL Server del cliente (base ERP, schema reportes).

| Check | Estado | Detalle |
|---|---|---|
| Schema reportes | PASS | Existe |
| Vistas vw_TrazabilidadFSC_* | PASS | 12/12 presentes (Base, Despachos, Ingresos, MovimientosPaquete, Produccion, Romaneos, SecaderoCiclos, SecaderoMovimientos, StockActual, StockActualLotes, StockActualPaquetes, StockActualProductoAgregado) |
| Columnas | PASS | Listado completo obtenido para las 12 vistas |
| Datos en StockActual | PASS | TOP 5 devuelve filas reales (paquetes FSC 100%, alerta OK_STOCK_TRAZABLE_MOVIMIENTOS) |
| Datos en Romaneos | PASS | TOP 5 devuelve filas reales (OK_ROMANEO_TRAZABLE, origenes FSC 100% y NO FSC) |

**Hallazgo relevante (seccion 9.3 del brief - resuelto):** Spec_Dashboard_Stock_FSC.md usa nombres de columna que NO existen en la vista real vw_TrazabilidadFSC_StockActual. Correcciones obligatorias documentadas en el brief: saldo -> cantidad_stock; volumen_p2 -> volumen_p2_stock; paquete_numero -> entidad_stock; descripcion_articulo -> descripcion; tipo_entidad -> tipo_entidad_stock. La spec de Romaneos coincide 1:1 con la vista real.

### Evidencia - Analisis de formato export/import API para suite FSC - 2026-07-03

**Objetivo:** determinar si el formato de export de dashboards ya validado (flujo API, plan Free/OSS) sirve para generar un JSON importable de la suite FSC.
**Plan tecnico resultante:** clients/norfor/PLAN_IMPORT_FSC_API.md
**Veredicto:** OBSERVED - el formato sirve como base; el importador v3 requiere 4 extensiones (resolver de field IDs, dashcards virtuales, DryRun, segunda pasada drill-through).

| Check | Estado | Detalle |
|---|---|---|
| Export real localizado y analizado | PASS | dashboard_export 2.json (5 dashboards, formato {exportedAt, sourceUrl, dashboards:[{dashboard, cards}]}) |
| Script de flujo validado analizado | PASS | metabase-migrate 3.js - export/import 100% API REST, compatible OSS |
| Compatibilidad OSS | PASS | No usa serialization Enterprise (coherente con bloqueo META-013 ya registrado) |
| Portabilidad de queries nativas | OBSERVED | dataset_query en MBQL nuevo (stages); 172/196 template-tags son field filters con field_id hardcodeado de la instancia origen - requieren resolver en destino |
| Cobertura de requisitos del brief | OBSERVED | Layout, filtros, defaults y static-lists viajan; v3 pierde cards de texto, no maneja tabs ni click_behavior (drill-through) |
| Riesgo de seguridad detectado | WARN | metabase-migrate 3.js en Descargas contiene credenciales reales embebidas - no copiar al repo; rotar contrasenas; v4 pide credenciales en runtime |

**Decision:** opcion B+C - un JSON por dashboard en el formato del export real + importador v4 portado a scripts/import_dashboards_api.ps1 (patron apply_template_local.ps1) con -DryRun.
**Piloto recomendado:** Romaneos (spec 1:1 con vista real, ejercita fecha + category multiple + texto).
**IDs A CONFIRMAR:** database_id de la conexion de reportes en Norfor, collection_id destino, field_ids (auto-resueltos post-sync 9.4), IDs de dashboards para drill-through (post-import).

### Evidencia - Generacion paquete piloto import API Dashboard 05 Romaneos - 2026-07-03

**Plan:** clients/norfor/PLAN_IMPORT_FSC_API.md (revisado en modo reviewer - PASS)
**Archivos generados:**
- clients/norfor/dashboards/fsc_05_romaneos.json (10 cards + 7 filtros segun Spec_Dashboard_Romaneos_FSC.md)
- scripts/import_dashboards_api.ps1 (importador v4, API REST Free/OSS)

**NO se ejecuto import. NO se creo nada en Metabase. Sin git add/commit.**

| Check | Estado | Detalle |
|---|---|---|
| JSON valido | PASS | Parseo OK, formato del export real validado {exportedAt, sourceUrl, dashboards:[{dashboard, cards}]} |
| 10 cards / 7 filtros | PASS | CARD-ROM-01..10 y F-ROM-01..07 de la spec, SQL sin modificar salvo bloque de filtros opcionales [[AND {{tag}}]] |
| Solo vista Romaneos, sin joins | PASS | 10/10 queries contra reportes.vw_TrazabilidadFSC_Romaneos; 0 JOIN; 0 tablas crudas |
| Sin credenciales | PASS | Grep de patrones sensibles sin hallazgos; importador pide credenciales con Read-Host -AsSecureString |
| Sin field IDs reales | PASS | 40/40 field filters con placeholder @@FIELD:vw_TrazabilidadFSC_Romaneos.<col>@@; database = @@DATABASE_ID@@ en 10/10 cards |
| Columnas de filtros existen en la vista | PASS | fecha, origen_fsc, alerta_romaneo, categoria, cliente_codigo, producto_codigo, paquete_numero (spec 1:1 confirmada 2026-07-03) |
| Layout | PASS | 12 dashcards (10 cards + 2 virtuales texto/heading), grilla 24 columnas, mappings 7/7 en cada card |
| PS1 con DryRun obligatorio | PASS | Exige -DryRun o -Execute explicito (nunca importa por defecto); DryRun sin red ni credenciales; sin comando clean ni deletes |
| Encoding | PASS | JSON y PS1 100% ASCII (regla CP1252) |
| Parse PowerShell del PS1 | A CONFIRMAR | pwsh no disponible en la maquina local - se valida con el DryRun en la VM |

**Notas de diseno:**
- Filtros F-ROM-01/02/03/06 como field filters (multi-select y date range lo exigen); F-ROM-04/05/07 como variables de texto (portables sin field ID).
- Defaults: Fecha = past90days (spec); Origen FSC y Alerta con dropdown static-list segun valores de la spec.
- Formato condicional por color (CARD-ROM-04 y 05) y drill-through a Dashboard 06: manual post-import, segun plan seccion 7.
- Limitacion conocida del resolver: indexa por nombre de tabla sin schema; si existieran dos tablas homonimas en schemas distintos la resolucion seria ambigua (no aplica hoy: el nombre vw_TrazabilidadFSC_* es unico).

**A CONFIRMAR antes de -Execute:**
- database_id de la conexion de reportes en Metabase Norfor (GET /api/database)
- collection_id destino de la suite FSC (o 0 = raiz)
- Sync de schema con las 12 vistas visibles en Metabase (brief seccion 9.4) - prerequisito del resolver de field IDs
- Aceptacion del dataset_query legacy por POST /api/card en v0.59.6.3 (lo prueba el piloto)

### Evidencia - Paquete piloto v4 orientado a VM Windows (RustDesk) - 2026-07-03

Iteracion sobre el paquete anterior para ejecucion dentro de la VM del cliente. **NO se ejecuto import. NO se creo nada en Metabase. Sin git add/commit.**

**Cambios en scripts/import_dashboards_api.ps1 (interfaz v4 definitiva):**
- Parametros: -MetabaseUrl (default http://localhost:3000), -ExportFile, -DatabaseName (default nombre de la conexion de reportes; resuelve database_id por nombre via GET /api/database), -DatabaseId (override manual), -CollectionPath (default Norfor/FSC; crea niveles faltantes, reusa existentes), -Username (opcional, fallback Read-Host), -DryRun.
- DryRun ahora es preflight completo de SOLO LECTURA: health, login, resolucion de base por nombre, metadata, validacion de que la vista referenciada este visible, resolucion de los 4 placeholders de field filter, plan de colecciones. No crea nada.
- Import real: sin -DryRun + confirmacion interactiva escribiendo IMPORTAR. Sin clean, sin DELETE, no modifica contenido existente.
- Compatible Windows PowerShell 5.1 y PowerShell 7 (sin sintaxis exclusiva de PS7).

**Documentos nuevos:**
- clients/norfor/dashboards/README_IMPORT_ROMANEOS_VM.md - procedimiento paso a paso en la VM (copia por RustDesk, DryRun obligatorio, import solo con aprobacion del leader, comandos en una linea y equivalente multilinea).
- clients/norfor/dashboards/VALIDACION_POST_IMPORT_ROMANEOS.md - checklist post-import (10 checks tecnicos + 5 controles Metabase vs SSMS de la spec + ajustes manuales pendientes).

| Check | Estado |
|---|---|
| JSON valido, 10 cards, 7 filtros (sin cambios vs evidencia anterior) | PASS |
| 10/10 queries solo contra reportes.vw_TrazabilidadFSC_Romaneos, sin joins | PASS |
| Sin credenciales; 40/40 field filters con placeholder; sin field IDs numericos | PASS |
| PS1: DryRun solo lectura, DatabaseName->id, DatabaseId manual, CollectionPath con creacion, Username param, AsSecureString, valida vista en metadata, dashcards virtuales, sin clean/DELETE, confirmacion IMPORTAR | PASS |
| README: VM Windows + RustDesk + localhost:3000 + DryRun primero + aprobacion explicita | PASS |
| ASCII puro en los 4 archivos | PASS |
| Parse PowerShell del PS1 | A CONFIRMAR (sin pwsh local; lo valida el DryRun en la VM) |

**Nota:** el DryRun ahora requiere credenciales de admin (solo para llamadas GET de validacion). El unico paso que escribe es el import real, protegido por doble barrera (sin -DryRun + confirmacion IMPORTAR + aprobacion previa del leader).

### Pendientes del bloque Dashboard FSC

- [ ] COUNT(*) de referencia sobre StockActual y Romaneos (linea base para validar cards)
- [ ] Queries de aceptacion de las specs (4 controles Romaneos, 3 controles Stock) contra la instancia del cliente
- [ ] Sync de schema en Metabase y verificacion de visibilidad de las 12 vistas (seccion 9.4 del brief)
- [ ] Restringir usuario INFORMES de db_datareader a GRANT SELECT ON SCHEMA::reportes (seccion 9.2 - cierra META-019)
- [ ] Construccion de dashboards por Opus segun brief (orden: 01, 05, 02/03/04, 06/07)
- [x] Piloto import API: generar fsc_05_romaneos.json + scripts/import_dashboards_api.ps1 con -DryRun (plan: clients/norfor/PLAN_IMPORT_FSC_API.md) - GENERADO 2026-07-03, sin ejecutar
- [ ] Piloto import API: copiar paquete a la VM por RustDesk + DryRun (README_IMPORT_ROMANEOS_VM.md) + import real solo con OK del leader + completar VALIDACION_POST_IMPORT_ROMANEOS.md

---

## Proximo paso

- Dashboard FSC Norfor: sesion Opus de construccion segun clients/norfor/DASHBOARD_FSC_BRIEF_OPUS.md (desbloqueada - vistas 12/12 PASS)
- META-019: ejecutar setup_sqlserver_user.ps1 en la instancia del cliente donde schema 'reportes' SI existe (para cerrar feature y restringir db_datareader)
- META-013: apply_template_local.ps1 (template semantico) - pendiente
- Fix hostname en client-config.json de Carpal (server-erp-carpal -> server-erp-carp)
