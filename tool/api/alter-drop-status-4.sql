USE dbintnegocios_dev;
GO

/* #8 Quitar status 4 Completado del modelo.
   Producto = 1 Por Contactar | 2 En Proceso | 3 Negocio Logrado.
   Filas FORM/bitácora con 4 se migran a 1+esp1 (mismo mapeo que Flutter).
   Idempotente. */

-- ── 1) Migrar hechos ───────────────────────────────────────
UPDATE GesCom.INT_NEG_FORM_ACCION_COMERCIAL
SET ID_STATUS = 1,
    ID_STATUS_ESP = 1
WHERE ID_STATUS = 4;
GO

UPDATE GesCom.INT_NEG_FORM_ACCION_COMERC_BITACORA
SET ID_STATUS = 1,
    ID_STATUS_ESP = 1
WHERE ID_STATUS = 4;
GO

-- ── 2) Quitar permisos (ternas) del status 4 ───────────────
DELETE FROM GesCom.INT_NEG_DIM_STATUS_ACCION_COMERCIAL
WHERE ID_STATUS = 4;
GO

-- ── 3) Quitar esp 5 y status 4 ─────────────────────────────
DELETE FROM GesCom.INT_NEG_DIM_STATUS_ESPECIFICO
WHERE ID_STATUS_ESP = 5 OR ID_STATUS = 4;
GO

DELETE FROM GesCom.INT_NEG_DIM_STATUS
WHERE ID_STATUS = 4;
GO

SELECT ID_STATUS, DESCRIP_STATUS FROM GesCom.INT_NEG_DIM_STATUS ORDER BY ID_STATUS;
SELECT ID_STATUS_ESP, ID_STATUS, DESCRIP_STATUS_ESP
FROM GesCom.INT_NEG_DIM_STATUS_ESPECIFICO
ORDER BY ID_STATUS, ID_STATUS_ESP;
GO
