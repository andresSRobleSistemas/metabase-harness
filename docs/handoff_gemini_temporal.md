# Handoff Temporal — Gemini CLI Agent

Este documento registra el estado del repositorio al momento del switch temporal de Claude a Gemini.

## 1. Motivo del Switch
Transición temporal debido a falta de disponibilidad de tokens en el entorno de Claude (Antigravity). Gemini actúa como agente de continuidad para diagnóstico, documentación y avances menores de bajo riesgo.

## 2. Estado Inicial Detectado (2026-05-26)
El proyecto se encuentra en la **Etapa 2 (Automatización)**. Se han validado exitosamente los flujos de instalación manual y se están probando los scripts de automatización en modo `-DryRun`. La VM de referencia actual es `server-erp-fore`.

## 3. Archivos Críticos Revisados
- `AGENTS.md`: Mapa de navegación del arnés.
- `CLAUDE.md`: Instrucciones y rol del agente líder.
- `feature_list.json`: Backlog de features y estado de cumplimiento.
- `progress/current.md`: Registro detallado de la última actividad y evidencia.
- `CHECKPOINTS.md`: Criterios de calidad y validación para el cierre de tareas.

## 4. Scripts Identificados por Categoría
- **Validación de Entorno:** `validate_vm_prerequisites.ps1`, `validate_metabase_env.ps1`, `validate_metabase_db_env.ps1`.
- **Instalación y Configuración:** `install_metabase_service.ps1`, `generate_metabase_config.ps1`, `fix_java_env.ps1`.
- **Validación de App/API:** `validate_metabase_api.ps1`, `validate_metabase_login.ps1`, `validate_metabase_service.ps1`.
- **Datos y Consultas:** `validate_metabase_databases.ps1`, `validate_metabase_query.ps1`, `connect_metabase_sqlserver.ps1`.
- **Gestión del Arnés:** `update_vm_scripts.ps1`, `new_client_progress.ps1`.

## 5. Estado Actual del Proyecto
- **META-007, META-009, META-010:** Validados en modo `-DryRun`.
- **META-010 (Sincronización real):** Es el próximo paso operativo en la VM `server-erp-fore`.
- **META-008 (Alta SQL Server via API):** En estado `future`, requiere implementación de lógica de conexión.

> Nota de consistencia: Aunque `META-007`, `META-009` y `META-010` figuran como `done` en `feature_list.json`, la evidencia registrada en `progress/current.md` confirma que, al momento del switch temporal, la validación disponible corresponde a ejecuciones en modo `-DryRun`. La ejecución real de `META-010` en la VM `server-erp-fore` sigue siendo el bloqueante operativo para considerar consolidada la sincronización de scripts en `C:\metabase\scripts\`.

## 6. Riesgos Abiertos
- **Encoding en Windows:** Se detectaron problemas de caracteres (em dashes y tildes) en la salida de consola Windows (CP1252), ya mitigados en algunos scripts pero a monitorear.
- **Sincronización de Scripts:** Pendiente asegurar que la VM tenga la última versión de los 14 scripts antes de proceder con automatizaciones.

## 7. Tareas Seguras (Gemini)
- Refinamiento de documentación técnica.
- Creación de templates SQL adicionales en `templates/sql/`.
- Actualización de `docs/manual-instalacion-metabase.md` con hallazgos de los DryRuns.
- Preparación de fichas de parametrización para nuevos clientes.

## 8. Tareas Bloqueadas (Solo Claude / Post-Switch)
- Ejecución real de scripts con impacto en VM.
- Refactorización de la arquitectura de scripts.
- Manejo de credenciales o secretos.
- Implementación de `META-008` (lógica de API compleja).

## 9. Próximo Paso Recomendado
Ejecutar `update_vm_scripts.ps1` sin `-DryRun` en la VM `server-erp-fore` para consolidar el arnés de scripts en la ruta definitiva `C:\metabase\scripts\`.

## 10. Prompt para retomar con Claude
> "Claude, retomamos el proyecto Metabase Harness. Revisá `docs/handoff_gemini_temporal.md` para ver el diagnóstico que dejó Gemini. Estamos listos para pasar de los DryRuns de la Etapa 2 a la ejecución real en `server-erp-fore`. Empecemos ejecutando `META-010` sin DryRun."
