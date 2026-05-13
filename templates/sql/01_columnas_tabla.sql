-- Template: listar columnas de una tabla específica
-- Compatible con: SQL Server
-- Uso: exploración de estructura antes de armar consultas de reporte
-- Reemplazar: <NOMBRE_TABLA>

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = '<NOMBRE_TABLA>'
ORDER BY ORDINAL_POSITION
