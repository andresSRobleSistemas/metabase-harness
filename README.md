# Metabase Harness

Arnés para validar instalación, configuración, parametrización y documentación de Metabase por cliente.

## Objetivo

Permitir que cada instalación de Metabase sea:

- repetible;
- validable;
- documentada;
- fácil de replicar en otro cliente;
- auditable por evidencias reales.

## Flujo base

```text
Claude local / arnés
        ↓
Genera pasos, scripts y checklist
        ↓
Técnico ejecuta en VM del cliente
        ↓
Se copia el output al repo
        ↓
El arnés analiza, documenta y define próximo paso
```

## Primer uso

```powershell
cd metabase-harness
powershell -ExecutionPolicy Bypass -File .\scripts\validate_metabase_env.ps1
```

Luego pegar el resultado en:

```text
progress/current.md
```

## Features iniciales

Ver `feature_list.json`.

La primera feature recomendada es:

```text
META-001 - Validar entorno base para Metabase
```
