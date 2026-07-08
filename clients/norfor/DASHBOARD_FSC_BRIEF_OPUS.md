# DASHBOARD_FSC_BRIEF_OPUS — Suite de Dashboards FSC en Metabase (Norfor)

**Fecha:** 2026-07-03
**Preparado por:** leader (arnés Metabase)
**Ejecutor destino:** Opus — sesión de construcción de dashboards
**Rama de trabajo:** `exec/NORFOR-FSC-dashboard`
**Estado del brief:** OBSERVED — ejecutable, con puntos A CONFIRMAR marcados en §9

---

## 1. Objetivo

Construir en el Metabase del cliente Norfor la suite de dashboards de **Trazabilidad FSC / Cadena de Custodia** definida en el material fuente. La capa técnica SQL (12 vistas en schema `reportes`) ya fue desarrollada y validada — **no se diseña SQL nuevo de vistas, no se reabren decisiones técnicas cerradas**. El trabajo es de capa de presentación: cards, filtros, drill-down y validación de coincidencia contra SQL Server.

## 2. Contexto del cliente

Parámetros no secretos en `clients/norfor/client-config.json`:

| Parámetro | Valor |
|---|---|
| Metabase | v0.59.6.3 (**OSS** — sin features Enterprise) |
| URL Metabase | `http://vm_norfor.internal.roble:3000` |
| SQL Server | `sql.internal.roble:1442` |
| Base ERP | `Roble0000` |
| Schema de reporting | `reportes` |
| Usuario SQL de Metabase | `INFORMES` |
| Conexión en Metabase | `Roble0000 - Reportes` |

Estado de instalación (evidencia en `progress/current.md`, 2026-06-09): bootstrap COMPLETO, smoke tests 6/6 PASS. **Atención:** a esa fecha el schema `reportes` NO existía en la instancia de Norfor y a `INFORMES` se le otorgó `db_datareader` como workaround. Ver §9.1.

## 3. Material fuente canónico

Carpeta: `/home/equipo/repos/dashboards_fsc_suite/` (corte 2026-07-01). Orden de precedencia ante conflicto:

1. **Specs formales** (`Spec_Dashboard_*.md`) — definición exacta de filtros, cards, SQL y validación.
2. **Suites de cierre técnico** (`Suite_*.md`) — semántica de vistas, alertas, reglas de interpretación.
3. **Mockups HTML** (`Dashboard_*.html`, `00_Index_Suite_Dashboards_FSC.html`) — layout y cards de referencia para los dashboards sin spec formal.
4. `Roadmap_Suite_FSC_RobleERP.md` y `estado_suite_fsc_robleerp.html` — estado y contexto.

Nota de consistencia: el Roadmap (escrito el 01/07 a la mañana) dice "11 vistas"; el índice HTML (misma fecha, más tarde) dice "12". La 12.ª es `vw_TrazabilidadFSC_Romaneos`, cerrada ese mismo día. **Vale 12.**

## 4. Capa técnica: las 12 vistas

Todas en schema `reportes`, prefijo `vw_TrazabilidadFSC_`:

| Bloque | Vista | Función |
|---|---|---|
| Trazabilidad base | `Base` | Remitos activos con paquete, origen FSC por MOV309 |
| Trazabilidad base | `Ingresos` | Compras RMP, origen FSC por MOV100 |
| Trazabilidad base | `MovimientosPaquete` | Historial de vida del paquete (alta MOV190 → estado actual). Limitada por diseño a `VERDE`/depósito 3 |
| Trazabilidad base | `Despachos` | Facturas vinculadas a remitos por cierre de cantidad/volumen |
| Stock vivo | `StockActualPaquetes` | Paquetes con stock > 0 |
| Stock vivo | `StockActualLotes` | Stock de lote/RMP sin paquete |
| Stock vivo | `StockActualProductoAgregado` | Stock sin entidad individualizable (marcado explícito, sin trazabilidad) |
| Stock vivo | `StockActual` | Consolidado UNION ALL de las tres anteriores — **vista preferida para tableros** |
| Secadero | `SecaderoMovimientos` | 1:1 contra MOV300 SEC (INS + SAS), sin pairing |
| Secadero | `SecaderoCiclos` | Pairing INS↔SAS vía MOV304 — vista indicada para KPIs de secadero |
| Producción | `Produccion` | PRO720 con origen FSC por dos patrones de enlace validados |
| Romaneos | `Romaneos` | ROM/ROM independiente, origen FSC por MOV309 por paquete |

## 5. Reglas que no se deben romper

Extraídas de las suites y del estado — son restricciones de diseño validadas con evidencia, no preferencias:

1. **Mapeo FSC canónico:** `CERTIFICADO` / `FSC 100%` → `FSC 100%` · `NO CERTIFICADO` / `NO FSC` → `NO FSC` · sin origen → `-`. No inventar categorías nuevas.
2. **Romaneo es vista independiente.** No existe clave documental ROM → REM en el ERP. **No reconstruir la cadena Romaneo → Remito → Factura** en ningún card (vínculos probados y descartados: por paquete+cliente+fecha 5,9% cobertura; por cliente+fecha+producto genera falsos positivos). `obs_referencia` es texto libre, no vínculo confiable.
3. **Stock y Producción son tablas vivas** (STK300, PRO720): los conteos varían entre corridas. Los dashboards muestran el "ahora"; auditoría con número fijo requiere snapshot diario futuro — **no modificar las vistas** para eso.
4. **Alertas `OK_*` no son alertas.** "Con alerta" = solo los estados no-OK. No contar `OK_STOCK_TRAZABLE_*`, `OK_PRODUCCION_TRAZABLE_*`, etc. como casos a revisar.
5. **Cobertura por volumen se calcula por unidad, sin mezclar:** paquetes/producto agregado en P² y M³; lotes/RMP en TN.
6. **`ROMANEO_SIN_ORIGEN_FSC`** significa "sin origen resoluble desde MOV309" — no implica que el paquete no tenga MOV309.
7. **No reabrir decisiones técnicas cerradas** (pairing MOV304, patrones de enlace PRO720, exclusión de MOV307 en Despachos) salvo evidencia nueva.
8. `PRODUCCION_SIN_PAQUETE_RMP` (LPA/CON/DOCUMENTAL_MOV_CLA, volumen en TN) **no es error** — es consumo de RMP no paquetizado, cuenta como trazado correcto.

## 6. Dashboards a construir (7)

| # | Dashboard | Vista(s) base | Spec formal | Mockup HTML |
|---|---|---|---|---|
| 01 | Stock FSC Vivo | `StockActual` | ✅ `Spec_Dashboard_Stock_FSC.md` (10 cards, 6 filtros) | `Dashboard_Stock_FSC.html` |
| 02 | Secadero FSC | `SecaderoCiclos` + `SecaderoMovimientos` | ❌ solo mockup | `Dashboard_Secadero_FSC.html` |
| 03 | Producción FSC | `Produccion` | ❌ solo mockup | `Dashboard_Produccion_FSC.html` |
| 04 | Despachos FSC | `Despachos` | ❌ solo mockup | `Dashboard_Despachos_FSC.html` |
| 05 | Romaneos FSC | `Romaneos` | ✅ `Spec_Dashboard_Romaneos_FSC.md` (10 cards, 7 filtros) | `Dashboard_Romaneos_FSC.html` |
| 06 | Auditoría por Paquete | todas (transversal, drill por `paquete_numero`) | ❌ solo mockup | `Dashboard_Auditoria_Paquete_FSC.html` |
| 07 | Ejecutivo FSC Consolidado | todas (KPIs consolidados) | ❌ solo mockup | `Dashboard_Ejecutivo_FSC.html` |

**Orden de construcción recomendado:** 01 y 05 primero (tienen spec formal con SQL card por card y queries de validación de aceptación — sirven de patrón), después 02/03/04 (derivar cards del mockup + suites), y al final 06 y 07 (transversales, dependen de que el resto exista para drill-through).

**Para los dashboards sin spec formal:** las cards se derivan del mockup HTML respectivo siguiendo el patrón de las dos specs existentes (KPI numbers arriba, distribución por alerta/origen, top N, tabla detalle, tabla "casos a revisar"). El SQL se escribe contra las columnas reales de la vista (verificar con `01_columnas_tabla.sql` de `templates/sql/` adaptado a vistas, o el paso §9.1). No inventar campos: si un campo del mockup no existe en la vista, marcarlo A CONFIRMAR en la evidencia, no aproximarlo.

**Regla específica — Dashboard 06 (Auditoría por Paquete):** la línea de vida del paquete que muestra el mockup (MOV309 → MOV190 → Stock → Secadero → Producción → Romaneo → Remito) se implementa como **consultas paralelas e independientes, cada una filtrada por `paquete_numero` sobre una vista existente** — una card por etapa. Prohibido:

- Reconstruir la trazabilidad con joins entre vistas.
- Unir ROM→REM ni ningún otro par de universos cuya relación no esté validada documentalmente (la aparición consecutiva de Romaneo y Remito en la línea de vida NO implica vínculo entre ellos — comparten paquete, no clave documental).
- Inventar continuidad: si una etapa no devuelve filas para el paquete consultado, la card muestra eso como **ausencia de evidencia** (ej. "sin registros en Secadero para este paquete"), nunca se rellena ni se infiere desde otra vista.

Advertencia sobre el bloque "Consolidación ejecutiva": el roadmap lo declara **no iniciado y sin alcance definido** a nivel de vista SQL. El Dashboard 07 se construye solo con cards sobre las vistas existentes (una card por bloque). Si algún KPI del mockup ejecutivo exigiera una vista consolidada nueva, eso es fuera de alcance: registrarlo como pendiente, no crear vistas.

## 7. Restricciones de plataforma y del arnés

- **Metabase 0.59.6.3 OSS:** sin serialization/export-import Enterprise (ya verificado: `v2-dump` falla — ver `progress/current.md`, META-013). Los dashboards se crean vía **API REST de Metabase o UI**, no por import nativo.
- Cards de tipo SQL nativo (`native query`) contra la conexión `Roble0000 - Reportes`. Los filtros de dashboard se conectan a las cards vía field filters o variables de template de Metabase.
- **Reglas del arnés** (CLAUDE.md / AGENTS.md): comandos para la VM en una sola línea; lógica compleja va en script `.ps1` ejecutado con `powershell -ExecutionPolicy Bypass -File <ruta>`; sin em dash ni Unicode especial en strings de `.ps1` (encoding CP1252); evidencia sanitizada en `progress/`; nada de credenciales en repo ni en outputs.
- Si se automatiza la creación de cards vía API, el script debe tener modo `-DryRun` y seguir el patrón de los scripts existentes en `scripts/`.

## 8. Criterios de aceptación globales

Un dashboard se considera validado cuando:

1. Los totales de las cards KPI **coinciden con la query equivalente ejecutada en SSMS** sobre la misma instancia, en corridas cercanas en el tiempo (las tablas vivas pueden variar levemente entre corridas — documentar el desfase si existe).
2. La distribución por alerta coincide con SSMS (para 01 y 05, usar las queries de "Validación de aceptación" incluidas al final de cada spec).
3. Los filtros no producen duplicación de filas al aplicarse.
4. Las tablas "casos a revisar" muestran exactamente los casos con alerta no-OK.
5. Hay evidencia sanitizada en `progress/` (tabla de checks PASS/FAIL por dashboard) antes de declarar cualquier dashboard `done`.

**Importante sobre los números documentados:** los valores de referencia del material fuente (13.561 renglones ROM, 166.891 filas PRO720, 72.690 movimientos SEC, 181 sin origen, etc.) corresponden a la instancia donde se desarrolló la suite, al 30/06–01/07/2026. **En Norfor los números serán otros.** La validación es siempre Metabase vs SSMS de la misma instancia — nunca contra los números del documento.

### 8.1 Checklist "listo para presentar al cliente"

Distinto de "dashboard validado" (puntos 1-5 de arriba, técnicos). Un dashboard recién se presenta al cliente cuando además cumple TODO lo siguiente:

- [ ] Dashboard ubicado en la colección/carpeta correcta de Metabase (no en la colección personal del admin).
- [ ] Nombre final visible validado (nombre de negocio, sin prefijos técnicos ni códigos internos).
- [ ] Orden visual de los dashboards de la suite definido (01→07 o el que se acuerde).
- [ ] Filtros globales configurados con defaults razonables (ej. fecha: últimos 90 días; origen FSC: Todos).
- [ ] Permisos/grupos de Metabase revisados: el usuario del cliente ve lo que debe ver y nada más.
- [ ] Todas las cards devuelven datos, o su estado "sin datos" está justificado y documentado (ej. alerta en cero = correcto).
- [ ] Drill-through probado (en particular paquete_numero → Dashboard 06).
- [ ] Validación SSMS vs Metabase documentada en `progress/` para ese dashboard.
- [ ] Pendientes A CONFIRMAR visibles en la evidencia — no ocultos ni omitidos.
- [ ] Sin campos técnicos innecesarios visibles al cliente (claves internas del ERP, campos `*_raw`, flags de fuente quedan como columnas ocultas/drill, según lo ya definido en las specs).

## 9. A CONFIRMAR antes de construir (bloqueantes suaves)

### 9.1 Despliegue de las vistas en la instancia de Norfor — **CONFIRMADO 2026-07-03**

**Resuelto.** Query ejecutada en SSMS contra la instancia de Norfor el 2026-07-03: schema `reportes` existe, **las 12 vistas `vw_TrazabilidadFSC_*` están desplegadas (12/12 PASS)**, listado de columnas obtenido para las 12, y tanto `StockActual` como `Romaneos` devuelven filas con datos reales del cliente. Evidencia en `progress/current.md`. Se conserva la query como referencia de re-validación:

```sql
USE Roble0000;

-- 1. Existe el schema?
SELECT name AS schema_existente FROM sys.schemas WHERE name = 'reportes';

-- 2. Las 12 vistas estan?
SELECT TABLE_NAME FROM INFORMATION_SCHEMA.VIEWS
WHERE TABLE_SCHEMA = 'reportes' AND TABLE_NAME LIKE 'vw_TrazabilidadFSC%'
ORDER BY TABLE_NAME;

-- 3. Columnas reales de cada vista (insumo para las cards)
SELECT v.TABLE_NAME AS vista, c.COLUMN_NAME, c.DATA_TYPE, c.ORDINAL_POSITION
FROM INFORMATION_SCHEMA.VIEWS v
JOIN INFORMATION_SCHEMA.COLUMNS c
  ON c.TABLE_SCHEMA = v.TABLE_SCHEMA AND c.TABLE_NAME = v.TABLE_NAME
WHERE v.TABLE_SCHEMA = 'reportes'
ORDER BY v.TABLE_NAME, c.ORDINAL_POSITION;
```

Si faltan vistas: **BLOCKED** — el despliegue de las vistas es prerequisito, no parte de este brief. Pegar el output sanitizado en `progress/` en cualquier caso. *(Ejecutada 2026-07-03: 12/12 PASS.)*

### 9.2 Usuario y permisos de la conexión

El índice HTML menciona `GRANT SELECT` para un usuario `metabase_reader`; el arnés de Norfor usa `INFORMES` (hoy con `db_datareader` temporal). Confirmar con qué usuario queda la conexión y ejecutar el pendiente documentado en `progress/current.md`: restringir a `GRANT SELECT ON SCHEMA::reportes` cuando las vistas existan (soporte: `scripts/setup_sqlserver_user.ps1`, META-019 — de paso cierra esa feature).

### 9.3 Campos de la spec de Stock — **CONFIRMADO 2026-07-03, con correcciones obligatorias**

Resuelto contra las columnas reales de `reportes.vw_TrazabilidadFSC_StockActual` (evidencia en `progress/current.md`). La vista usa la nomenclatura de la Suite StockVivo, **no** la del SQL de la spec. Al construir las cards del Dashboard 01, Opus debe reemplazar en TODO el SQL de `Spec_Dashboard_Stock_FSC.md`:

| En la spec (NO existe en la vista) | Campo real en `vw_TrazabilidadFSC_StockActual` |
|---|---|
| `saldo` | `cantidad_stock` |
| `volumen_p2` | `volumen_p2_stock` (ídem `volumen_m3_stock`, `volumen_tn_stock`) |
| `paquete_numero` | `entidad_stock` (agregar `tipo_entidad_stock = 'PAQUETE'` cuando la card refiera específicamente a paquetes) |
| `descripcion_articulo` | `descripcion` |
| `tipo_entidad` (filtro F-STK-03) | `tipo_entidad_stock` |

Los demás campos de la spec de Stock (`origen_fsc`, `fuente_origen`, `alerta_stock`, `deposito`, `producto_codigo`, `categoria`) existen tal cual. Los KPI "en stock" usan `cantidad_stock > 0` como equivalente de `saldo > 0`.

**Spec de Romaneos: coincide 1:1 con la vista real** — las 25 columnas del SQL de la spec existen con esos nombres exactos. Sin cambios.

### 9.4 Sync de Metabase

Tras confirmar 9.1, correr sync de schema en la conexión `Roble0000 - Reportes` y verificar que las 12 vistas sean visibles en Metabase antes de crear cards.

## 10. Entregables esperados de la sesión Opus

1. Los 7 dashboards creados en el Metabase de Norfor (o los que el despliegue de vistas permita, con faltantes documentados).
2. Si hubo automatización: scripts `.ps1` nuevos en `scripts/` con `-DryRun`, siguiendo convenciones de `docs/conventions.md`.
3. Evidencia por dashboard en `progress/` (formato tabla de checks, sanitizada).
4. Actualización de `progress/current.md` con estado y próximos pasos.
5. Registro de todo error nuevo en `docs/errores-conocidos.md`.
6. Pendientes descubiertos (campos faltantes, vistas no desplegadas, KPIs sin vista de soporte) documentados como A CONFIRMAR — nunca resueltos inventando.

---

*Fuentes: `/home/equipo/repos/dashboards_fsc_suite/` (12 vistas, corte 01/07/2026) · `clients/norfor/client-config.json` · `progress/current.md` (instalación Norfor 2026-06-09) · `feature_list.json` (META-013, META-019).*
