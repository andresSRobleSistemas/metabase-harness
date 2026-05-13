# Checkpoints globales — Metabase Harness

Toda feature debe cumplir estos criterios además de sus criterios específicos.

## C1 - Evidencia real

Debe existir evidencia en `progress/`, por ejemplo:

- output de PowerShell;
- captura transcripta;
- resultado de API;
- estado del servicio;
- prueba de conexión;
- consulta ejecutada.

## C2 - Sin credenciales expuestas

No puede quedar en el repo:

- contraseñas;
- tokens;
- cadenas de conexión completas con password;
- usuarios sensibles;
- IPs públicas si no corresponde compartirlas.

Usar placeholders:

```text
<MB_DB_USER>
<MB_DB_PASSWORD>
<CLIENTE_HOST>
```

## C3 - Validación reproducible

El paso debe poder repetirse con comandos documentados en `docs/verification.md` o scripts en `scripts/`.

## C4 - Manual actualizado

Si el paso funcionó, debe agregarse o corregirse en:

```text
docs/manual-instalacion-metabase.md
```

## C5 - Errores conocidos actualizados

Si apareció un error nuevo, debe agregarse a:

```text
docs/errores-conocidos.md
```

## C6 - Estado de feature actualizado

`feature_list.json` debe reflejar el estado real:

```text
pending / in_progress / blocked / review / done / rejected
```

## C7 - Reviewer final

Una feature no pasa a `done` sin revisión de criterios y evidencia.

## C8 - Portabilidad

El procedimiento debe poder ejecutarse en otro cliente ajustando solo variables:

- nombre del cliente;
- host;
- puerto;
- ruta de instalación;
- credenciales;
- nombre de base;
- nombre del servicio.
