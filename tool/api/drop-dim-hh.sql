USE dbintnegocios_dev;
GO

/* Elimina INT_NEG_DIM_HH: no tiene FKs entrantes; Flutter no la usa;
   la hora operativa está en FORM.HH_CITA / VISITA.FCH_HH_VISITA. Idempotente. */

IF OBJECT_ID(N'GesCom.INT_NEG_DIM_HH', N'U') IS NOT NULL
BEGIN
    DROP TABLE GesCom.INT_NEG_DIM_HH;
END
GO
