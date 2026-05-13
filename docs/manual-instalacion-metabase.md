# Manual definitivo — Instalación y configuración de Metabase

> Este documento se completa únicamente con pasos probados con éxito.

## 1. Alcance

Este manual describe cómo instalar, configurar, parametrizar y validar Metabase para clientes.

## 2. Arquitectura recomendada

```text
Windows VM
 ├── Java
 ├── Metabase JAR
 ├── Servicio Windows
 ├── Base interna PostgreSQL o H2 según definición
 └── Conexión a base de reportes
```

## 3. Prevalidación del entorno

### Objetivo

Confirmar que la VM está preparada para ejecutar Metabase.

### Script

```powershell
powershell -ExecutionPolicy Bypass -File .\validate_metabase_env.ps1
```

### Resultado esperado

- Java disponible.
- Puerto 3000 disponible o identificado.
- Servicio Metabase inexistente o identificado.
- Archivo `metabase.jar` ubicado.
- Variables de entorno revisadas.

### Estado

Pendiente de primera validación real.

## 4. Instalación como servicio Windows

Pendiente.

## 5. Parametrización por cliente

Pendiente.

## 6. Validación de API

Pendiente.

## 7. Conexión a base de datos

Pendiente.

## 8. Generación de templates

Pendiente.

## 9. Consultas SQL para Metabase

Pendiente.

## 10. Validación de informes

Pendiente.
