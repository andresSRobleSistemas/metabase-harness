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

### Síntoma

El comando `java -version` falla.

### Causa probable

Java no está instalado o no está agregado al PATH del sistema.

### Solución sugerida

Instalar Java compatible con la versión de Metabase utilizada y reiniciar la sesión de PowerShell.

### Estado

Plantilla preventiva. Pendiente de validación real.
