# Convenciones — Metabase Harness

## Nombres de features

Usar prefijo:

```text
META-001
META-002
META-003
```

## Nombres de scripts

Usar formato:

```text
validate_<area>.ps1
install_<area>.ps1
check_<area>.ps1
```

Ejemplos:

```text
validate_metabase_env.ps1
validate_metabase_service.ps1
validate_metabase_api.ps1
```

## Nombres de archivos en progress

```text
progress/META-001_env_validation_<cliente>.md
progress/errors/META-001_java_not_found_<cliente>.md
```

## Placeholders obligatorios

No guardar datos sensibles. Usar:

```text
<CLIENTE>
<HOST>
<PORT>
<DB_NAME>
<DB_USER>
<DB_PASSWORD>
<SERVICE_NAME>
<INSTALL_PATH>
```

## Documentación

Todo paso exitoso debe tener:

1. Objetivo.
2. Prerrequisitos.
3. Comando.
4. Resultado esperado.
5. Evidencia.
6. Posibles errores.
7. Corrección.
