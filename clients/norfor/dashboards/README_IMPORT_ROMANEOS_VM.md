# README - Import piloto Dashboard 05 Romaneos FSC (VM Windows Norfor)

**Ejecucion:** dentro de la VM Windows del cliente, por Escritorio Remoto / RustDesk.
**Metabase:** local en `http://localhost:3000` (servicio NSSM con metabase.jar - NO detener el servicio, el import es 100% via API con Metabase corriendo).
**Conexion de datos en Metabase:** `Roble0000 - Reportes` (sync de schema ya ejecutado).
**Plan de referencia:** `clients/norfor/PLAN_IMPORT_FSC_API.md`

## Que hace y que NO hace

- Crea (solo contenido NUEVO): la ruta de coleccion `Norfor/FSC` si no existe, una subcoleccion `Romaneos FSC`, 10 preguntas SQL nativas y el dashboard con 12 dashcards (10 cards + 2 de texto) y 7 filtros.
- NO borra ni modifica nada existente. No tiene comando clean.
- NO toca la base PostgreSQL interna de Metabase.
- NO guarda credenciales: el password se pide en runtime con `Read-Host -AsSecureString`.

## Paso 1 - Copiar archivos a la VM (RustDesk)

Copiar desde el repo local manteniendo la estructura relativa (los comandos de abajo asumen que se ejecutan parados en la carpeta raiz copiada, ej. `C:\repos\metabase-harness\`):

```
scripts\import_dashboards_api.ps1
clients\norfor\dashboards\fsc_05_romaneos.json
clients\norfor\dashboards\README_IMPORT_ROMANEOS_VM.md
clients\norfor\dashboards\VALIDACION_POST_IMPORT_ROMANEOS.md
```

## Paso 2 - Abrir PowerShell y posicionarse en la carpeta

```
cd C:\repos\metabase-harness
```

(ajustar si se copio a otra carpeta; lo importante es que existan `.\scripts\` y `.\clients\norfor\dashboards\` relativos a donde se este parado)

## Paso 3 - DryRun (OBLIGATORIO como primera ejecucion)

El DryRun valida todo en modo solo lectura: login, resolucion de la base por nombre, visibilidad de la vista `reportes.vw_TrazabilidadFSC_Romaneos` en metadata, resolucion de los placeholders de field filters y la ruta de coleccion. **No crea coleccion, ni cards, ni dashboard.** Pide usuario/password del admin de Metabase (solo para consultas de lectura).

Comando en una linea (formato preferido del arnes):

```
powershell -ExecutionPolicy Bypass -File .\scripts\import_dashboards_api.ps1 -MetabaseUrl "http://localhost:3000" -ExportFile ".\clients\norfor\dashboards\fsc_05_romaneos.json" -DatabaseName "Roble0000 - Reportes" -CollectionPath "Norfor/FSC" -Username "<USUARIO_ADMIN_METABASE>" -DryRun
```

Equivalente multilinea (identico efecto):

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\import_dashboards_api.ps1 `
  -MetabaseUrl "http://localhost:3000" `
  -ExportFile ".\clients\norfor\dashboards\fsc_05_romaneos.json" `
  -DatabaseName "Roble0000 - Reportes" `
  -CollectionPath "Norfor/FSC" `
  -Username "<USUARIO_ADMIN_METABASE>" `
  -DryRun
```

Reemplazar `<USUARIO_ADMIN_METABASE>` por el email del admin real. Si se omite `-Username`, el script lo pide en runtime.

## Paso 4 - Revisar la salida del DryRun

Debe terminar en `RESULTADO FINAL: DRYRUN PASS` con:

- `PASS: '<base>' -> ID <n>` (base resuelta por nombre).
- `PASS: vista 'vw_TrazabilidadFSC_Romaneos' visible en metadata`.
- `PASS: todos los placeholders resueltos` (4 field filters: fecha, origen_fsc, alerta_romaneo, categoria).
- El plan de que se crearia (colecciones, 10 cards, dashboard, 12 dashcards).

Si falla la vista o algun placeholder: correr sync de schema en Admin > Databases > Roble0000 - Reportes y repetir el DryRun. Registrar cualquier FAIL en `progress/current.md` (comando, error resumido, causa probable).

## Paso 5 - Import real (SOLO con aprobacion explicita del leader)

**No ejecutar sin OK explicito.** Mismo comando sin `-DryRun`. El script ademas pide confirmacion escribiendo `IMPORTAR`.

Comando en una linea:

```
powershell -ExecutionPolicy Bypass -File .\scripts\import_dashboards_api.ps1 -MetabaseUrl "http://localhost:3000" -ExportFile ".\clients\norfor\dashboards\fsc_05_romaneos.json" -DatabaseName "Roble0000 - Reportes" -CollectionPath "Norfor/FSC" -Username "<USUARIO_ADMIN_METABASE>"
```

Equivalente multilinea:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\import_dashboards_api.ps1 `
  -MetabaseUrl "http://localhost:3000" `
  -ExportFile ".\clients\norfor\dashboards\fsc_05_romaneos.json" `
  -DatabaseName "Roble0000 - Reportes" `
  -CollectionPath "Norfor/FSC" `
  -Username "<USUARIO_ADMIN_METABASE>"
```

Debe terminar en `RESULTADO FINAL: PASS` con la URL del dashboard creado (`http://localhost:3000/dashboard/<id>`).

## Paso 6 - Validar en Metabase

Abrir `http://localhost:3000`, ir a la coleccion `Norfor/FSC/Romaneos FSC` y completar el checklist de `VALIDACION_POST_IMPORT_ROMANEOS.md`. En particular: las 5 KPI arriba con datos, la distribucion por alerta coincidiendo con el Control 2 de la spec en SSMS, y los filtros aplicando sin duplicar filas.

## Si algo falla

- El script NO borra nada; un import parcial se limpia manualmente desde la UI (archivar) si el leader lo indica.
- Registrar en `progress/current.md`: comando ejecutado, error resumido, causa probable, correccion sugerida, resuelto o pendiente.
- Errores repetibles: documentarlos tambien en `docs/errores-conocidos.md`.

## Parametros opcionales del script

| Parametro | Default | Uso |
|---|---|---|
| `-MetabaseUrl` | `http://localhost:3000` | URL local de Metabase en la VM |
| `-DatabaseName` | `Roble0000 - Reportes` | Nombre exacto de la conexion en Metabase |
| `-DatabaseId` | 0 | Alternativa manual si el nombre no resuelve (pisa la busqueda por nombre) |
| `-CollectionPath` | `Norfor/FSC` | Ruta de coleccion destino; crea los niveles faltantes |
| `-Username` | (vacio) | Email del admin; si falta se pide en runtime |
| `-DryRun` | off | Solo lectura, no crea nada. Obligatorio como primera ejecucion |
