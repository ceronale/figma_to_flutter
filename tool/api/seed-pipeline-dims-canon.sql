USE dbintnegocios_dev;
GO

/* Canon único del pipeline comercial (DIM).
   Leer esto = entender el modelo:

   STATUS            → estados macro (chips UI)
   STATUS_ESPECIFICO → subestados; cada uno pertenece a UN status
   ACCION_COMERC     → producto / acción comercial
   STATUS_ACCION_COMERCIAL → matriz de PERMISO:
       "esta acción admite este status con este status_esp"

   Defaults Flutter/API al cambiar status:
     1 → esp 1 | 2 → esp 2 (también 3) | 3 → esp 4

   Producto = 3 status (sin Completado). Idempotente. */

-- ── 1) STATUS ──────────────────────────────────────────────
UPDATE GesCom.INT_NEG_DIM_STATUS
SET DESCRIP_STATUS = v.d,
    FCH_ULT_ACTUALIZ = CAST('2026-12-07' AS date)
FROM (VALUES
    (1, N'Por Contactar'),
    (2, N'En Proceso'),
    (3, N'Negocio Logrado')
) AS v(id, d)
WHERE GesCom.INT_NEG_DIM_STATUS.ID_STATUS = v.id;

INSERT INTO GesCom.INT_NEG_DIM_STATUS (ID_STATUS, DESCRIP_STATUS, FCH_ULT_ACTUALIZ)
SELECT v.id, v.d, CAST('2026-12-07' AS date)
FROM (VALUES
    (1, N'Por Contactar'),
    (2, N'En Proceso'),
    (3, N'Negocio Logrado')
) AS v(id, d)
WHERE NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_DIM_STATUS t WHERE t.ID_STATUS = v.id
);
GO

-- ── 2) STATUS_ESPECIFICO (subestados) ──────────────────────
UPDATE GesCom.INT_NEG_DIM_STATUS_ESPECIFICO
SET ID_STATUS = v.st,
    DESCRIP_STATUS_ESP = v.d,
    FCH_ULT_ACTUALIZ = CAST('2026-12-07' AS date)
FROM (VALUES
    (1, 1, N'Contactado'),
    (2, 2, N'Cita agendada'),
    (3, 2, N'Propuesta enviada'),
    (4, 3, N'Negocio logrado')
) AS v(esp, st, d)
WHERE GesCom.INT_NEG_DIM_STATUS_ESPECIFICO.ID_STATUS_ESP = v.esp;

INSERT INTO GesCom.INT_NEG_DIM_STATUS_ESPECIFICO (ID_STATUS_ESP, ID_STATUS, DESCRIP_STATUS_ESP, FCH_ULT_ACTUALIZ)
SELECT v.esp, v.st, v.d, CAST('2026-12-07' AS date)
FROM (VALUES
    (1, 1, N'Contactado'),
    (2, 2, N'Cita agendada'),
    (3, 2, N'Propuesta enviada'),
    (4, 3, N'Negocio logrado')
) AS v(esp, st, d)
WHERE NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_DIM_STATUS_ESPECIFICO t WHERE t.ID_STATUS_ESP = v.esp
);
GO

-- ── 3) TERNAS: cada acción × pares status/esp válidos ──────
-- Pares canónicos (todas las acciones 1–6):
--   (1,1) (2,2) (2,3) (3,4)
INSERT INTO GesCom.INT_NEG_DIM_STATUS_ACCION_COMERCIAL (ID_ACCION_COMERC, ID_STATUS, ID_STATUS_ESP, FCH_ULT_ACTUALIZ)
SELECT v.a, v.s, v.e, CAST('2026-12-07' AS date)
FROM (VALUES
    (1,1,1),(1,2,2),(1,2,3),(1,3,4),
    (2,1,1),(2,2,2),(2,2,3),(2,3,4),
    (3,1,1),(3,2,2),(3,2,3),(3,3,4),
    (4,1,1),(4,2,2),(4,2,3),(4,3,4),
    (5,1,1),(5,2,2),(5,2,3),(5,3,4),
    (6,1,1),(6,2,2),(6,2,3),(6,3,4)
) AS v(a,s,e)
WHERE EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_DIM_ACCION_COMERC a WHERE a.ID_ACCION_COMERC = v.a
)
AND EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_DIM_STATUS_ESPECIFICO e
    WHERE e.ID_STATUS = v.s AND e.ID_STATUS_ESP = v.e
)
AND NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_DIM_STATUS_ACCION_COMERCIAL t
    WHERE t.ID_ACCION_COMERC = v.a AND t.ID_STATUS = v.s AND t.ID_STATUS_ESP = v.e
);
GO

-- Vista rápida del canon
SELECT 'STATUS' AS capa, CAST(ID_STATUS AS varchar(10)) AS id, DESCRIP_STATUS AS descripcion
FROM GesCom.INT_NEG_DIM_STATUS
UNION ALL
SELECT 'ESP', CAST(ID_STATUS_ESP AS varchar(10)), DESCRIP_STATUS_ESP
FROM GesCom.INT_NEG_DIM_STATUS_ESPECIFICO
ORDER BY capa, id;
GO
