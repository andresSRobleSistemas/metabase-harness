# Mapa de navegación para agentes — Metabase Harness

Este archivo es el punto de entrada para cualquier agente que trabaje en este repo.

No es una biblia completa: es un mapa. Leer solo lo necesario cuando sea necesario.

## 1. Antes de empezar

1. Leer `AGENTS.md`.
2. Leer `feature_list.json`.
3. Leer `progress/current.md`.
4. Revisar `docs/verification.md`.
5. Ejecutar o pedir ejecución del script correspondiente.
6. No cerrar una feature sin evidencia real.

## 2. Mapa del repositorio

| Archivo / carpeta | Qué contiene | Cuándo leerlo |
|---|---|---|
| `AGENTS.md` | Mapa de navegación del arnés | Siempre al inicio |
| `CLAUDE.md` | Rol leader para Claude Code | Auto-cargado por Claude |
| `feature_list.json` | Backlog de tareas Metabase | Siempre al iniciar |
| `CHECKPOINTS.md` | Criterios globales de cierre | Antes de cerrar una feature |
| `docs/architecture.md` | Arquitectura del proceso Metabase | Antes de diseñar cambios |
| `docs/verification.md` | Comandos y validaciones canónicas | Antes de validar |
| `docs/manual-instalacion-metabase.md` | Manual definitivo en construcción | Al consolidar pasos exitosos |
| `docs/errores-conocidos.md` | Anexo de errores y soluciones | Cuando aparezca un error |
| `progress/current.md` | Estado de la sesión actual | Siempre al iniciar |
| `progress/history.md` | Historial append-only | Solo para recuperar contexto |
| `progress/errors/` | Evidencia de errores puntuales | Al registrar fallos |
| `scripts/` | Scripts PowerShell de validación | Al ejecutar pruebas en VM |
| `.claude/agents/` | Roles del arnés | Para orquestación |

## 3. Reglas duras

1. Claude corre localmente, no en la VM del cliente.
2. En la VM del cliente solo se ejecutan scripts o comandos puntuales.
3. Ningún paso se considera validado sin evidencia copiada en `progress/`.
4. Todo error nuevo se documenta en `docs/errores-conocidos.md`.
5. Todo paso exitoso y repetible se consolida en `docs/manual-instalacion-metabase.md`.
6. No se exponen credenciales en `progress/`, screenshots, logs ni documentación.
7. Si un output contiene contraseña, token, usuario sensible o cadena de conexión, se debe sanitizar.
8. Una feature solo pasa a `done` con revisión y evidencia.

## 4. Flujo recomendado

```text
leader → explorer → implementer → tester → reviewer
```

Para tareas simples, el leader puede trabajar directo sobre documentación y scripts.

Para instalación real en cliente:

```text
1. Leader prepara checklist/script.
2. Técnico ejecuta en VM.
3. Técnico pega output sanitizado.
4. Leader analiza.
5. Reviewer valida si cumple criterios.
6. Se actualiza manual y errores conocidos.
```

## 5. Regla anti-teléfono-descompuesto

Los detalles largos van a `progress/`.

La respuesta al leader debe ser:

```text
Resumen de máximo 10 líneas.
Ruta del archivo con detalle.
Estado: OK / OBSERVADO / BLOQUEADO.
```
