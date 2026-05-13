-- Template: listar tablas disponibles en la base del cliente
-- Compatible con: SQL Server
-- Uso: validación inicial de conexión y exploración de esquema

SELECT
    TABLE_SCHEMA,
    TABLE_NAME,
    TABLE_TYPE
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_SCHEMA, TABLE_NAME
