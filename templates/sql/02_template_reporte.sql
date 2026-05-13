-- Template genérico de reporte
-- Compatible con: SQL Server
-- Uso: base para cualquier consulta de reporte en Metabase
-- Reemplazar: <TABLA_PRINCIPAL>, <CAMPO_FECHA>, <CAMPO_CLAVE>, <CONDICION>

SELECT
    <CAMPO_CLAVE>       AS id,
    <CAMPO_FECHA>       AS fecha,
    COUNT(*)            AS cantidad
FROM <TABLA_PRINCIPAL>
WHERE
    <CAMPO_FECHA> >= DATEADD(MONTH, -1, GETDATE())
    AND <CONDICION>
GROUP BY
    <CAMPO_CLAVE>,
    <CAMPO_FECHA>
ORDER BY
    <CAMPO_FECHA> DESC
