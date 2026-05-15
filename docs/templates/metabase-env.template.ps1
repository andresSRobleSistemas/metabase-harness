# Configuracion de Metabase — <NOMBRE_CLIENTE>
# Generado   : <FECHA>
# Version    : <VERSION_METABASE>
# Responsable: <TECNICO>
#
# USO: copiar este archivo a C:\metabase\config\metabase-env.ps1 en la VM cliente
#      y reemplazar todos los placeholders <...> con los valores reales.
#      NO subir este archivo con valores reales al repositorio.

# === Base interna (PostgreSQL) ===
$env:MB_DB_TYPE   = "postgres"
$env:MB_DB_HOST   = "<MB_DB_HOST>"
$env:MB_DB_PORT   = "<MB_DB_PORT>"
$env:MB_DB_DBNAME = "<MB_DB_DBNAME>"
$env:MB_DB_USER   = "<MB_DB_USER>"
$env:MB_DB_PASS   = "<MB_DB_PASS>"

# === Servidor web ===
$env:MB_JETTY_HOST = "0.0.0.0"
$env:MB_JETTY_PORT = "<MB_JETTY_PORT>"
$env:MB_SITE_URL   = "<MB_SITE_URL>"
$env:MB_SITE_NAME  = "<NOMBRE_CLIENTE> - Reportes"

# === Seguridad ===
$env:MB_PASSWORD_COMPLEXITY = "strong"
$env:MB_PASSWORD_LENGTH     = "10"

# === Java (ajustar segun RAM disponible en la VM) ===
$env:JAVA_OPTS = "-Xmx768m -Xms256m"

# === Logs ===
$env:MB_LOG_DIR = "C:\metabase\logs"
