# Sesión actual — Metabase Harness

## Feature actual

Ninguna en progreso.

Recomendación inicial:

```text
META-001 - Validar entorno base para Metabase
```

## Contexto

El arnés corre localmente en la máquina del técnico.
Los scripts se ejecutan manualmente en la VM del cliente.
Los outputs deben pegarse acá sanitizados.

## Decisiones tomadas

- No instalar Claude en servidores de clientes.
- Usar scripts PowerShell para validación.
- Documentar pasos exitosos en el manual.
- Documentar errores en anexo de errores conocidos.

## Evidencia

Pendiente.

## Bloqueos

Ninguno.

## Próximo paso

Ejecutar `scripts/validate_metabase_env.ps1` en una VM de prueba o cliente y pegar el resultado.
