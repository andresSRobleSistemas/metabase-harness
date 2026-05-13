# Arquitectura — Arnés Metabase

## Objetivo del sistema

Crear un proceso repetible para instalar, configurar, validar y documentar Metabase en distintos clientes.

## Principio operativo

Claude y el arnés corren localmente.
La VM del cliente solo ejecuta scripts o comandos controlados.

```text
Repo local → scripts/checklists → VM cliente → output → repo local → documentación
```

## Componentes

| Componente | Función |
|---|---|
| `AGENTS.md` | Mapa operativo |
| `CLAUDE.md` | Reglas del leader |
| `feature_list.json` | Backlog de instalación/configuración |
| `scripts/` | Validaciones PowerShell |
| `progress/` | Evidencia y memoria externa |
| `docs/` | Manual final y errores conocidos |

## Decisiones arquitectónicas

1. No instalar Claude Code en servidores de clientes.
2. Ejecutar validaciones de forma manual o asistida.
3. Sanitizar toda evidencia antes de guardarla.
4. Cada cliente debe poder parametrizarse con variables.
5. El manual final se construye solo con pasos probados.

## Flujo por cliente

1. Validar entorno.
2. Instalar dependencias.
3. Instalar o configurar Metabase.
4. Crear servicio.
5. Validar puerto/API.
6. Parametrizar variables.
7. Conectar DB.
8. Probar consulta.
9. Documentar.
10. Archivar evidencia.
