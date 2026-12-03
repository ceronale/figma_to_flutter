USE dbintnegocios_dev;
GO

/* Completa DIM_STATUS_ACCION_COMERCIAL para PATCH (RN-021/022).
   idStatus 1–4 (Por Contactar / En Proceso / Negocio Logrado / Completado).
   Esp default: 1→1, 2→2, 3→4, 4→5. Esp 3 (Propuesta enviada) sigue válido bajo En Proceso.
   Idempotente. */
INSERT INTO GesCom.INT_NEG_DIM_STATUS_ACCION_COMERCIAL (ID_ACCION_COMERC, ID_STATUS, ID_STATUS_ESP, FCH_ULT_ACTUALIZ)
SELECT v.a, v.s, v.e, CAST('2026-12-02' AS date)
FROM (VALUES
    (1,1,1),(1,2,2),(1,2,3),(1,3,4),(1,4,5),
    (2,1,1),(2,2,2),(2,2,3),(2,3,4),(2,4,5),
    (3,1,1),(3,2,2),(3,2,3),(3,3,4),(3,4,5),
    (4,1,1),(4,2,2),(4,2,3),(4,3,4),(4,4,5),
    (5,1,1),(5,2,2),(5,2,3),(5,3,4),(5,4,5),
    (6,1,1),(6,2,2),(6,2,3),(6,3,4),(6,4,5)
) AS v(a,s,e)
WHERE NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_DIM_STATUS_ACCION_COMERCIAL t
    WHERE t.ID_ACCION_COMERC = v.a AND t.ID_STATUS = v.s AND t.ID_STATUS_ESP = v.e
);
GO

UPDATE GesCom.INT_NEG_FORM_ACCION_COMERCIAL
SET ID_STATUS_ESP = CASE ID_STATUS
    WHEN 1 THEN 1
    WHEN 2 THEN 2
    WHEN 3 THEN 4
    WHEN 4 THEN 5
    ELSE ID_STATUS_ESP
END
WHERE ID_STATUS IS NOT NULL;
GO
