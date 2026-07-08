# PLAN_IMPORT_FSC_API — Generación de JSON importable para la suite FSC (Metabase OSS, vía API)

**Fecha:** 2026-07-03
**Rama:** exec/NORFOR-FSC-dashboard
**Estado:** OBSERVED — plan ejecutable; el formato validado sirve como base pero requiere extensión del importador
**Alcance:** plan técnico. NO incluye el JSON final ni ejecución de import.

---

## 1. Veredicto

**OBSERVED.** Sí se puede generar un archivo JSON importable para crear la suite FSC con mínima intervención manual, usando el formato del export real ya validado (`dashboard_export`) y el flujo API del script `metabase-migrate` v3. Pero el script v3 tal cual **no alcanza**: pierde cards de texto, no maneja tabs, no resuelve field IDs de field filters entre instancias y no soporta drill-through. Se necesita un importador v4 (recomendado: port a `.ps1` según convenciones del arnés) con 4 extensiones acotadas (ver §5).

## 2. Fuentes analizadas (reales, no inventadas)

| Fuente | Ubicación | Rol |
|---|---|---|
| Export real multi-dashboard (5 dashboards, ~1.9 MB) | `~/Descargas/metabase para forestal/Arquitectura BI/migrate/dashboard_export 2.json` | Formato de referencia — funcionó en el flujo validado |
| Script export/import v3 | misma carpeta, `metabase-migrate 3.js` | Flujo validado por API REST (compatible OSS) |
| Exports previos (v1, single-dashboard) | `~/Descargas/METABASE MIGRACION/dashboard_export*.json` | Histórico, formato viejo `{dashboard, cards}` — NO usar |
| Brief FSC | `clients/norfor/DASHBOARD_FSC_BRIEF_OPUS.md` | Qué construir |
| Specs formales | `dashboards_fsc_suite/Spec_Dashboard_{Stock,Romaneos}_FSC.md` | Filtros y cards exactos |
| Evidencia SSMS 2026-07-03 | `progress/current.md` | 12/12 vistas presentes, StockActual y Romaneos con datos |

**Nota previa registrada (progress, META-013):** `java -jar metabase.jar export/import` FALLA en OSS v0.59.6.3 (exclusivo Enterprise). El flujo válido en Free/OSS es exclusivamente API REST — exactamente lo que hace `metabase-migrate` v3. Coherente con la regla "no serialization Enterprise".

## 3. Estructura real del formato de export (verificada, no inferida)

```
{
  "exportedAt": "<ISO>",
  "sourceUrl": "<url origen>",
  "dashboards": [
    {
      "dashboard": { id, name, description, collection_id, parameters[], dashcards[], tabs[], width, ... },
      "cards":     [ { id, name, display, dataset_query, visualization_settings, description, ... } ]
    }
  ]
}
```

Puntos verificados sobre el export real:

- **`dataset_query` viene en formato MBQL nuevo** (`{"lib/type": "mbql/query", "database": N, "stages": [...]}`); el stage nativo trae `native` (SQL), `template-tags` y `lib/type`. `legacy_query` viene vacío. El POST `/api/card` del import v3 lo acepta tal cual (solo pisa `database`). Para el JSON **generado** por nosotros conviene el formato legacy documentado (`{"type":"native","native":{"query","template-tags"},"database":N}`), que la API acepta y es más simple de generar sin errores.
- **Template-tags del export real: 172 `type: "dimension"` (field filters) y 24 `type: "text"`.** Los field filters embeben `field_id` numérico de la instancia ORIGEN (ej. 9148). **Esos IDs no existen o difieren en Norfor** — es el principal obstáculo de portabilidad. Los tags `text` son 100% portables.
- **`parameters` del dashboard** usan `id` corto propio (ej. "9806ed64") — portables tal cual. Tipos vistos: `string/=`, `string/contains`, `number/=`, `date/all-options`, `date/relative`. Soportan `default` y `values_source_type: static-list` (portables); no se observó `values_source` tipo card (que requeriría remapeo).
- **`parameter_mappings`** de los dashcards apuntan a `["dimension", ["template-tag", "<nombre>"]]` + `card_id` — portables una vez remapeado `card_id` (v3 ya lo hace).
- **Dashcards virtuales** (texto/heading, `card_id: null`): existen en el export real (ej. 5 en Stock, 11 en Secadero). **El import v3 los filtra y los pierde.**
- **Tabs:** el dashboard Secadero del export tiene 3 tabs; v3 no crea tabs ni envía `dashboard_tab_id` — las cards caen en un solo lienzo.
- **`click_behavior`: 0 ocurrencias en el export real.** El drill-through entre dashboards NUNCA fue parte del flujo validado.
- Campos como `result_metadata`, `entity_id`, `creator`, `view_count` son de solo lectura — se ignoran al importar. `table_id`/`field_id` a nivel card no aplican para cards nativas.

## 4. Comparación contra el brief FSC — qué exige la suite

| Requisito del brief / specs | ¿Lo cubre el formato + v3? |
|---|---|
| Cards SQL nativas contra `Roble0000 - Reportes` | SI — es exactamente el caso validado |
| Layout (row/col/size) | SI — v3 lo preserva |
| Filtros texto (producto, paquete, cliente) | SI — tags `text`, portables |
| Filtros Category múltiple (origen_fsc, alerta, categoría, depósito) | PARCIAL — requieren field filter (`dimension`) → resolver field IDs en destino (§5.1) |
| F-ROM-01 Date Range | PARCIAL — ídem, field filter sobre `fecha` |
| Defaults de filtros (checklist 8.1: últimos 90 días, Todos) | SI — `parameters[].default` viaja en el JSON |
| Dropdowns con lista fija (Tipo Volumen, Unidad — patrón del export real) | SI — `values_source_type: static-list` es portable |
| Cards de texto / headings de sección (mockups) | NO con v3 — extensión §5.2 |
| Drill-through `paquete_numero` → Dashboard 06 | NO — `click_behavior` requiere IDs de dashboards destino post-creación (§5.4) o carga manual |
| Colecciones | SI — v3 crea una colección por dashboard; `parent_id` configurable |
| Tabs | NO con v3 — se decide diseñar la suite FSC **sin tabs** (los mockups no los exigen) para no extender esto |

## 5. Diseño elegido: opción B + C (un JSON por dashboard, mismo formato validado, importador v4)

- **B:** un archivo `fsc_<nn>_<nombre>.json` por dashboard, cada uno con la envolvente `{exportedAt, sourceUrl, dashboards:[<una entrada>]}` — mismo formato que el export real, importable de a uno (piloto) o en lote.
- **C:** importador v4 como script del arnés: `scripts/import_dashboards_api.ps1 -DryRun` (port de v3 a PowerShell, patrón `apply_template_local.ps1`, que ya hace login/GET/POST/PUT contra la API). Alternativa: mantener Node (`metabase-migrate v4.js`) — requiere confirmar Node.js en la VM; por convención del arnés se prefiere `.ps1`.

Descartadas: **A** (un único JSON monolítico — impide pilotear y aísla peor los fallos), **D** (manual asistido — solo como fallback por card que falle).

### Extensiones del importador v4 (las 4, acotadas)

1. **Resolver de field IDs (la clave).** En el JSON generado, los field filters llevan placeholder simbólico en lugar de ID: `"dimension": ["field", "@@FIELD:vw_TrazabilidadFSC_Romaneos.fecha@@", null]`. El importador, antes de crear cards: `GET /api/database/<DatabaseId>/metadata` → índice `tabla|columna → field_id` (mismo patrón ya validado en `apply_template_local.ps1`) → reemplaza placeholders. Placeholder no resoluble = FAIL de esa card con log, nunca aproximar.
2. **Dashcards virtuales:** pasar los dashcards con `card_id: null` (texto/heading) tal cual al `PUT /dashboard/:id/cards`, sin filtrarlos.
3. **DryRun y verificación:** modo `-DryRun` (plan sin escritura); al final, GET del dashboard creado y conteo de dashcards vs esperado.
4. **Segunda pasada de drill-through (post-import, opcional):** cuando existan los 7 dashboards, un paso `-LinkPhase` setea `click_behavior` (columna `paquete_numero` → Dashboard 06) con los IDs reales recién creados. Si se pospone, el drill-through se configura manual (5 minutos por dashboard en UI).

### Generación del JSON (contenido nuestro, estructura de ellos)

- SQL de cards: desde `Spec_Dashboard_Romaneos_FSC.md` (1:1 con vista real) y `Spec_Dashboard_Stock_FSC.md` **con los renombres obligatorios de §9.3 del brief** (saldo→cantidad_stock, etc.).
- Patrón de filtros: el "Tablero de Stock" del export real es el modelo estructural (mismos widgets, static-list, mappings).
- Placeholders obligatorios: `"database": "@@DATABASE_ID@@"` (v3 lo pisa igual con TargetDatabaseId), field filters `@@FIELD:vista.columna@@`, `sourceUrl` genérico, sin credenciales ni emails en el JSON.

## 6. IDs de Metabase que faltan — A CONFIRMAR

| ID | Cómo obtenerlo | Estado |
|---|---|---|
| `database_id` de la conexión `Roble0000 - Reportes` en Norfor | `GET /api/database` (hay script `validate_metabase_databases.ps1`) | A CONFIRMAR |
| `collection_id` padre para la suite FSC (checklist 8.1: no colección personal) | `GET /api/collection` o crear "Trazabilidad FSC" | A CONFIRMAR |
| `field_id` de cada columna usada en field filters | Resueltos automáticamente por el importador v4 (§5.1); **prerequisito: sync de schema con las 12 vistas visibles (brief §9.4)** | A CONFIRMAR (pendiente sync) |
| IDs de los 7 dashboards creados (para drill-through a 06) | Salida del propio import; segunda pasada | A CONFIRMAR (post-import) |
| Node.js disponible en VM Norfor (solo si no se porta a .ps1) | `node --version` | A CONFIRMAR / evitable con port a .ps1 |

## 7. Automático vs manual

**Importable automático:** colecciones, cards SQL nativas completas, layout, cards de texto (con §5.2), filtros de dashboard con defaults y static-lists, mappings filtro↔card, field filters (con resolver §5.1).

**Manual (o segunda pasada):** drill-through a Dashboard 06; orden visual de la suite y permisos/grupos (checklist 8.1); validación SSMS vs Metabase por card (criterios §8 del brief — siempre manual por definición); ajustes finos de formato visual que el mockup pida y `visualization_settings` no capture.

## 8. Riesgos

1. **Field IDs (mitigado por diseño):** import sin sync previo de las vistas → placeholders irresolubles. Mitigación: prerequisito §9.4 + FAIL explícito por card.
2. **Seguridad — credenciales reales en `metabase-migrate 3.js` y URL/emails en los exports de Descargas.** NO copiar esos archivos al repo. El v4 pide credenciales en runtime (patrón `Read-Host -AsSecureString` de `apply_template_local.ps1`). Recomendado además: rotar las contraseñas expuestas en ese archivo suelto.
3. **Comando `clean` del v3 borra TODOS los dashboards del destino.** No portarlo al v4, o portarlo con confirmación explícita + filtro por colección.
4. **Formato MBQL nuevo vs legacy:** generamos legacy; si el POST `/api/card` de v0.59.6.3 rechazara algún caso, el piloto lo detecta con 1 dashboard (por eso piloto primero).
5. **`visualization_settings` con referencias por nombre de columna:** si el SQL generado nombra columnas distinto a lo que espera el settings, la card renderiza por defecto (no rompe). Verificar en piloto.
6. **Tablas vivas:** los conteos varían entre corridas (regla 3 del brief) — la validación acepta desfase documentado.
7. Multi-select en filtros Category exige field filter sí o sí (una variable `text` no soporta selección múltiple) — no hay atajo que evite el resolver.

## 9. Piloto recomendado: **Romaneos (Dashboard 05)**

Razones sobre Stock:

1. La spec de Romaneos coincide **1:1** con la vista real (§9.3 del brief) — cero renombres, menor riesgo de error de SQL.
2. Ejercita los **tres** tipos de filtro (Date Range, Category múltiple, Text) — valida el resolver de field IDs completo en un solo piloto. Stock no tiene filtro de fecha.
3. `vw_TrazabilidadFSC_Romaneos` devuelve datos reales (evidencia 2026-07-03) y la spec trae queries de validación de aceptación.

Stock (01) va inmediatamente después, reaprovechando el patrón del "Tablero de Stock" del export real.

### Secuencia del piloto (cuando se apruebe ejecutar)

1. Confirmar sync de schema (brief §9.4) y obtener `database_id` + `collection_id` (una llamada API cada uno).
2. Generar `fsc_05_romaneos.json` (10 cards + 7 filtros según spec, placeholders).
3. Escribir `scripts/import_dashboards_api.ps1` (v4) con `-DryRun`.
4. DryRun en VM: `powershell -ExecutionPolicy Bypass -File C:\repos\<ruta>\import_dashboards_api.ps1 -DryRun`
5. Import real del piloto → validación SSMS vs Metabase (queries de aceptación de la spec) → evidencia en `progress/`.
6. Si PASS: generar los 6 JSON restantes con el mismo generador.
