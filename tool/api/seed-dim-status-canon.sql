USE dbintnegocios_dev;
GO

/* Preferir tool/api/seed-pipeline-dims-canon.sql (status + esp + ternas juntos).
   Canon GET /dim-status — 3 estados de producto. */
UPDATE GesCom.INT_NEG_DIM_STATUS
SET DESCRIP_STATUS = v.d,
    FCH_ULT_ACTUALIZ = CAST('2026-09-30' AS date)
FROM (VALUES
    (1, N'Por Contactar'),
    (2, N'En Proceso'),
    (3, N'Negocio Logrado')
) AS v(id, d)
WHERE GesCom.INT_NEG_DIM_STATUS.ID_STATUS = v.id;
GO

SELECT ID_STATUS, DESCRIP_STATUS, FCH_ULT_ACTUALIZ
FROM GesCom.INT_NEG_DIM_STATUS
ORDER BY ID_STATUS;
GO
