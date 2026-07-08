# VALIDACION POST-IMPORT - Dashboard 05 Romaneos FSC (Norfor)

**Fecha de ejecucion:** ____________
**Ejecutado por:** ____________
**Modo previo:** DryRun PASS el ____________ (obligatorio antes del import real)
**Dashboard URL:** http://localhost:3000/dashboard/____ (completar con el ID que devuelve el script)

Marcar cada item con PASS / FAIL / N/A y completar detalle. Un FAIL no se oculta: se registra en `progress/current.md` con comando, error, causa probable y correccion sugerida.

## Checklist tecnico

| # | Check | Estado | Detalle |
|---|---|---|---|
| 1 | Dashboard `Romaneos FSC` creado y abre sin error | | |
| 2 | Ubicado en la coleccion `Norfor/FSC/Romaneos FSC` (no en coleccion personal del admin) | | |
| 3 | 10 cards creadas (CARD-ROM-01 a 10) + 2 dashcards de texto (nota superior y heading "Casos a revisar") | | |
| 4 | 7 filtros presentes: Fecha, Origen FSC, Alerta, Cliente, Producto, Categoria, Paquete | | |
| 5 | Default de Fecha = ultimos 90 dias; dropdowns de Origen FSC y Alerta muestran los valores de la spec | | |
| 6 | Todas las cards devuelven datos (o su "sin datos" esta justificado, ej. alerta en cero) | | |
| 7 | Filtros aplican sin duplicar filas (probar Origen FSC = FSC 100% y comparar el total) | | |
| 8 | Cada card usa SQL nativo contra `reportes.vw_TrazabilidadFSC_Romaneos` (abrir 2 cards al azar y verificar el FROM; sin joins, sin tablas crudas) | | |
| 9 | Sin credenciales en los archivos copiados a la VM ni en el repo | | |
| 10 | Sin field IDs hardcodeados del origen en `fsc_05_romaneos.json` (los IDs se resolvieron en el import; el JSON conserva los placeholders `@@FIELD:...@@`) | | |

## Validacion Metabase vs SSMS (misma instancia, corridas cercanas)

Estado general: [ ] PENDIENTE / [ ] REALIZADA

Queries de aceptacion al final de `Spec_Dashboard_Romaneos_FSC.md` (los numeros de referencia del documento fuente NO aplican - comparar siempre contra el SSMS de Norfor). Ejecutar con los filtros del dashboard en su estado default salvo indicacion:

| # | Control | Card | Query SSMS | Valor SSMS | Valor Metabase | Coincide |
|---|---|---|---|---|---|---|
| C1 | Total filas | CARD-ROM-01 (sin filtro de fecha, seleccionar rango completo) | Control 1 de la spec | | | |
| C2 | Distribucion alerta/origen/fuente | CARD-ROM-06 | Control 2 de la spec | | | |
| C3 | Sin paquete (esperado 0) | filtro Alerta = ROMANEO_SIN_PAQUETE sobre CARD-ROM-01 | Control 3 de la spec | | | |
| C4 | Origen no mapeado (esperado 0) | filtro Alerta = ROMANEO_ORIGEN_NO_MAPEADO sobre CARD-ROM-01 | Control 4 de la spec | | | |
| C5 | Casos a revisar | CARD-ROM-10 = filas con ROMANEO_SIN_ORIGEN_FSC en SSMS | derivado del Control 2 | | | |

Nota: la vista es tabla viva - un desfase leve entre corridas se documenta, no invalida (regla 3 del brief).

## Ajustes manuales pendientes (post-import, segun plan seccion 7)

- [ ] Formato condicional de color: CARD-ROM-04 (verde >= 98) y CARD-ROM-05 (naranja > 0)
- [ ] Drill-through `paquete_numero` -> Dashboard 06 Auditoria (segunda pasada, cuando el 06 exista)
- [ ] Nombre final visible y orden de la suite (checklist 8.1 del brief - al cierre de la suite completa)
- [ ] Permisos/grupos del cliente sobre la coleccion `Norfor/FSC`

## Observaciones

(espacio libre: desfases documentados, cards con formato a pulir, pendientes A CONFIRMAR descubiertos - nunca resueltos inventando)

---

**Al terminar:** volcar este checklist (sanitizado, sin credenciales ni datos sensibles) en `progress/current.md` como evidencia del piloto. El dashboard NO se declara `done` sin la validacion SSMS realizada.
