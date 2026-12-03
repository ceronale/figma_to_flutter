USE dbintnegocios_dev;
GO

/* Extra seed para oficial Ana Torres (OF-10421) — enriquecer resumen / seguimiento.
   Idempotente por ID_REG / ID_CLTE. */

-- Alinear labels de status con RN-046 (pivote totales)
UPDATE GesCom.INT_NEG_DIM_STATUS SET DESCRIP_STATUS = N'Por Contactar', FCH_ULT_ACTUALIZ = CAST('2026-12-02' AS date) WHERE ID_STATUS = 1;
UPDATE GesCom.INT_NEG_DIM_STATUS SET DESCRIP_STATUS = N'En Proceso',     FCH_ULT_ACTUALIZ = CAST('2026-12-02' AS date) WHERE ID_STATUS = 2;
UPDATE GesCom.INT_NEG_DIM_STATUS SET DESCRIP_STATUS = N'Negocio Logrado', FCH_ULT_ACTUALIZ = CAST('2026-12-02' AS date) WHERE ID_STATUS = 3;
UPDATE GesCom.INT_NEG_DIM_STATUS SET DESCRIP_STATUS = N'Completado',     FCH_ULT_ACTUALIZ = CAST('2026-12-02' AS date) WHERE ID_STATUS = 4;
GO

-- Más clientes en cartera de Ana
INSERT INTO GesCom.INT_NEG_BD_CLIENTE (
    ID_CLTE, TIPO_CLTE, NOM_CLTE, COD_GRUPO, COD_MEGA_GRUPO, NOM_OFICIAL,
    CLASIF_SISTEMATICA, DESCRIP_COD_SEG, DESCRIP_COD_SUBSEG, COD_OFIC,
    DESCRIP_OFIC_CLUSTER, DESCRIP_REGION, FCH_ACTUALIZ
)
SELECT
    v.ID_CLTE, v.TIPO_CLTE, v.NOM_CLTE, v.COD_GRUPO, v.COD_MEGA_GRUPO, v.NOM_OFICIAL,
    v.CLASIF_SISTEMATICA, v.DESCRIP_COD_SEG, v.DESCRIP_COD_SUBSEG, v.COD_OFIC,
    v.DESCRIP_OFIC_CLUSTER, v.DESCRIP_REGION, v.FCH_ACTUALIZ
FROM (VALUES
    (N'J-31000111-2', N'J', N'Distribuidora Mercal C.A.', N'GRP-ALI-01', N'MEGA-CENTRO', N'Ana Torres', N'Prioritario', N'Empresas', N'Distribucion', 101, N'Cluster centro', N'Capital', CAST('2026-11-10' AS date)),
    (N'J-31000222-5', N'J', N'Transporte Oriente Express C.A.', N'GRP-RET-03', N'MEGA-ORIENTE', N'Ana Torres', N'En desarrollo', N'Empresas', N'Transporte', 101, N'Cluster centro', N'Capital', CAST('2026-11-10' AS date)),
    (N'V-19884556-1', N'N', N'Valeria Gomez', N'GRP-ALI-01', N'MEGA-CENTRO', N'Ana Torres', N'Premium', N'Personas', N'Premium', 101, N'Cluster centro', N'Capital', CAST('2026-11-10' AS date)),
    (N'V-20111222-4', N'N', N'Daniel Torres', N'GRP-SERV-02', N'MEGA-CENTRO', N'Ana Torres', N'Masivo', N'Personas', N'Masivo', 101, N'Cluster centro', N'Capital', CAST('2026-11-10' AS date))
) AS v(
    ID_CLTE, TIPO_CLTE, NOM_CLTE, COD_GRUPO, COD_MEGA_GRUPO, NOM_OFICIAL,
    CLASIF_SISTEMATICA, DESCRIP_COD_SEG, DESCRIP_COD_SUBSEG, COD_OFIC,
    DESCRIP_OFIC_CLUSTER, DESCRIP_REGION, FCH_ACTUALIZ
)
WHERE NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_BD_CLIENTE t WHERE t.ID_CLTE = v.ID_CLTE
);
GO

-- Perfil → cartera canónica OF-10421
INSERT INTO GesCom.INT_NEG_PERFIL_CLTE_MERCANTIL (
    ID_CLTE, TIPO_CLTE, INDIC_RFM, CARNET_OFICIAL, NOM_OFICIAL, COD_ACTIV_ECON_CIIU3, DESCRIP_COD_ACTIV_ECON_CIIU3,
    FCH_NACIM, EDAD, SEXO, EDO_CIVIL, PAIS_NACIM, NAC, NIVEL_EDUC, PROF, NRO_HIJO, HOBBY,
    NOM_EMP_TRABAJO, NOM_CARGO_EMP_TRABAJO, COM, INDIC_ACTIV, INDIC_MELE, INDIC_MELP, FCH_INIC_REL,
    INDIC_AUTORIZ_PCLC, ID_TIPO_CONTACTO_PREFER, INDIC_CLTE_NOMDO, VOL_NEG, VTA_ULT_MM,
    RENTAB_CLTE_TIPOL, RENTAB_UTIL, CANT_PRODUC_CLTE_CROSSSELING, DIRECC_SITIO_WEB, OBSERV, FCH_ULT_ACTUALIZ
)
SELECT
    v.ID_CLTE, v.TIPO_CLTE, v.INDIC_RFM, v.CARNET_OFICIAL, v.NOM_OFICIAL, v.COD_ACTIV_ECON_CIIU3, v.DESCRIP_COD_ACTIV_ECON_CIIU3,
    v.FCH_NACIM, v.EDAD, v.SEXO, v.EDO_CIVIL, v.PAIS_NACIM, v.NAC, v.NIVEL_EDUC, v.PROF, v.NRO_HIJO, v.HOBBY,
    v.NOM_EMP_TRABAJO, v.NOM_CARGO_EMP_TRABAJO, v.COM, v.INDIC_ACTIV, v.INDIC_MELE, v.INDIC_MELP, v.FCH_INIC_REL,
    v.INDIC_AUTORIZ_PCLC, v.ID_TIPO_CONTACTO_PREFER, v.INDIC_CLTE_NOMDO, v.VOL_NEG, v.VTA_ULT_MM,
    v.RENTAB_CLTE_TIPOL, v.RENTAB_UTIL, v.CANT_PRODUC_CLTE_CROSSSELING, v.DIRECC_SITIO_WEB, v.OBSERV, v.FCH_ULT_ACTUALIZ
FROM (VALUES
    (N'J-31000111-2', N'J', N'Medio', N'OF-10421', N'Ana Torres', N'4630', N'Distribucion de alimentos', NULL, NULL, NULL, NULL, N'Venezuela', N'Venezolana', NULL, NULL, NULL, NULL, N'Distribuidora Mercal C.A.', N'Cliente empresa', N'Alimentos', N'Activo', CAST(1 AS bit), CAST(0 AS bit), CAST('2022-01-10' AS date), CAST(1 AS bit), 1, CAST(1 AS bit), 800000.00, 50000.00, N'Media', 0.10, 1, NULL, N'Prospecto de linea', CAST('2026-11-15' AS date)),
    (N'J-31000222-5', N'J', N'Bajo', N'OF-10421', N'Ana Torres', N'4923', N'Transporte de carga', NULL, NULL, NULL, NULL, N'Venezuela', N'Venezolana', NULL, NULL, NULL, NULL, N'Transporte Oriente Express C.A.', N'Cliente empresa', N'Transporte', N'Activo', CAST(0 AS bit), CAST(0 AS bit), CAST('2023-05-01' AS date), CAST(1 AS bit), 2, CAST(0 AS bit), 350000.00, 22000.00, N'Baja', 0.06, 1, NULL, N'Interes en flotilla', CAST('2026-11-15' AS date)),
    (N'V-19884556-1', N'N', N'Alto', N'OF-10421', N'Ana Torres', N'0000', N'Persona natural', CAST('1990-03-12' AS date), 36, N'Femenino', N'Soltera', N'Venezuela', N'Venezolana', N'Universitario', N'Comerciante', 0, N'Lectura', N'Independiente', N'Duena', N'Comercio', N'Activo', CAST(1 AS bit), CAST(0 AS bit), CAST('2017-09-01' AS date), CAST(1 AS bit), 1, CAST(0 AS bit), 90000.00, 6000.00, N'Alta', 0.12, 1, NULL, N'Hipotecario en analisis', CAST('2026-11-15' AS date)),
    (N'V-20111222-4', N'N', N'Medio', N'OF-10421', N'Ana Torres', N'0000', N'Persona natural', CAST('1988-08-22' AS date), 38, N'Masculino', N'Casado', N'Venezuela', N'Venezolana', N'Tecnico', N'Supervisor', 1, N'Futbol', N'Servicios Andinos C.A.', N'Supervisor', N'Servicios', N'Activo', CAST(0 AS bit), CAST(0 AS bit), CAST('2019-11-11' AS date), CAST(1 AS bit), 2, CAST(1 AS bit), 40000.00, 2500.00, N'Media', 0.08, 1, NULL, N'Nomina + credito personal', CAST('2026-11-15' AS date))
) AS v(
    ID_CLTE, TIPO_CLTE, INDIC_RFM, CARNET_OFICIAL, NOM_OFICIAL, COD_ACTIV_ECON_CIIU3, DESCRIP_COD_ACTIV_ECON_CIIU3,
    FCH_NACIM, EDAD, SEXO, EDO_CIVIL, PAIS_NACIM, NAC, NIVEL_EDUC, PROF, NRO_HIJO, HOBBY,
    NOM_EMP_TRABAJO, NOM_CARGO_EMP_TRABAJO, COM, INDIC_ACTIV, INDIC_MELE, INDIC_MELP, FCH_INIC_REL,
    INDIC_AUTORIZ_PCLC, ID_TIPO_CONTACTO_PREFER, INDIC_CLTE_NOMDO, VOL_NEG, VTA_ULT_MM,
    RENTAB_CLTE_TIPOL, RENTAB_UTIL, CANT_PRODUC_CLTE_CROSSSELING, DIRECC_SITIO_WEB, OBSERV, FCH_ULT_ACTUALIZ
)
WHERE NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_PERFIL_CLTE_MERCANTIL t
    WHERE t.ID_CLTE = v.ID_CLTE AND t.CARNET_OFICIAL = v.CARNET_OFICIAL
);
GO

-- Contactos
INSERT INTO GesCom.INT_NEG_CONTACTO_CLTE (
    ID_CLTE, TIPO_CLTE, TIPO_REL, ID_RELAC, NOM_RELAC, TIPO_CONTACTO, CATEG_CONTACTO, CATEG_CONTACTO_DET, FCH_ULT_ACTUALIZ
)
SELECT
    v.ID_CLTE, v.TIPO_CLTE, v.TIPO_REL, v.ID_RELAC, v.NOM_RELAC, v.TIPO_CONTACTO, v.CATEG_CONTACTO, v.CATEG_CONTACTO_DET, v.FCH_ULT_ACTUALIZ
FROM (VALUES
    (N'J-31000111-2', N'J', N'Representante', N'V-40404040-4', N'Luis Mercal', N'Telefono', N'Decisor', N'0212-5550202', CAST('2026-11-12' AS date)),
    (N'J-31000222-5', N'J', N'Representante', N'V-50505050-5', N'Ana Express', N'Correo', N'Decisor', N'ana.express@example.com', CAST('2026-11-12' AS date)),
    (N'V-19884556-1', N'N', N'Titular', N'V-19884556-1', N'Valeria Gomez', N'Telefono', N'Titular', N'0412-5550303', CAST('2026-11-12' AS date)),
    (N'V-20111222-4', N'N', N'Titular', N'V-20111222-4', N'Daniel Torres', N'Correo', N'Titular', N'daniel.torres@example.com', CAST('2026-11-12' AS date))
) AS v(ID_CLTE, TIPO_CLTE, TIPO_REL, ID_RELAC, NOM_RELAC, TIPO_CONTACTO, CATEG_CONTACTO, CATEG_CONTACTO_DET, FCH_ULT_ACTUALIZ)
WHERE NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_CONTACTO_CLTE t
    WHERE t.ID_CLTE = v.ID_CLTE AND t.ID_RELAC = v.ID_RELAC
);
GO

/* Gestiones Ana — mix de status/acción para pivote y seguimiento (nov 2026).
   ID_STATUS: 1 Abierto, 2 En proceso, 3 Cerrado, 4 Cancelado
   ID_STATUS_ESP: 1 Contactado, 2 Cita, 3 Propuesta, 4 Cerrado ganado, 5 Cerrado perdido
*/
INSERT INTO GesCom.INT_NEG_FORM_ACCION_COMERCIAL (
    NRO_PER, ID_CLTE, ID_ACCION_COMERC, ID_STATUS, ID_STATUS_ESP, FCH_CITA, HH_CITA, ID_TIPO_CONTACTO,
    NOM_CONTACTO, COMENT, MTO_OPORT, TIPO_CARGA, NOM_OFICIAL, INDIC_OPORT_CONCRETA_EFECT, ID_REG, FCH_PROC
)
SELECT
    v.NRO_PER, v.ID_CLTE, v.ID_ACCION_COMERC, v.ID_STATUS, v.ID_STATUS_ESP, v.FCH_CITA, v.HH_CITA, v.ID_TIPO_CONTACTO,
    v.NOM_CONTACTO, v.COMENT, v.MTO_OPORT, v.TIPO_CARGA, v.NOM_OFICIAL, v.INDIC_OPORT_CONCRETA_EFECT, v.ID_REG, v.FCH_PROC
FROM (VALUES
    -- Linea credito: abiertos / proceso / cerrado / cancelado
    (CAST(202611005 AS bigint), N'J-31000111-2', 1, 1, 1, CAST('2026-11-22' AS date), N'09:00', 2, N'Luis Mercal', N'Primer contacto linea Mercal', 80000.00, N'MANUAL', N'ana.torres@example.com', CAST(0 AS bit), 5, CAST('2026-11-15' AS date)),
    (CAST(202611006 AS bigint), N'J-31000222-5', 1, 2, 3, CAST('2026-11-24' AS date), N'11:00', 1, N'Ana Express', N'Propuesta enviada flotilla', 95000.00, N'MANUAL', N'ana.torres@example.com', CAST(0 AS bit), 6, CAST('2026-11-16' AS date)),
    (CAST(202611007 AS bigint), N'V-19884556-1', 1, 3, 4, CAST('2026-11-10' AS date), N'15:00', 1, N'Valeria Gomez', N'Linea personal cerrada ganada', 15000.00, N'MANUAL', N'ana.torres@example.com', CAST(1 AS bit), 7, CAST('2026-11-10' AS date)),
    (CAST(202611008 AS bigint), N'V-20111222-4', 1, 4, 5, CAST('2026-11-08' AS date), N'10:00', 4, N'Daniel Torres', N'Cliente desistio del credito', 12000.00, N'MANUAL', N'ana.torres@example.com', CAST(0 AS bit), 8, CAST('2026-11-08' AS date)),
    -- Nomina
    (CAST(202611009 AS bigint), N'J-31000222-5', 2, 1, 1, CAST('2026-11-27' AS date), N'14:00', 3, N'Ana Express', N'Explorar ampliacion nomina', 55000.00, N'MANUAL', N'ana.torres@example.com', CAST(0 AS bit), 9, CAST('2026-11-20' AS date)),
    (CAST(202611010 AS bigint), N'J-31000111-2', 2, 2, 2, CAST('2026-11-29' AS date), N'16:00', 2, N'Luis Mercal', N'Cita nomina Mercal', 40000.00, N'MANUAL', N'ana.torres@example.com', CAST(0 AS bit), 10, CAST('2026-11-21' AS date)),
    (CAST(202611011 AS bigint), N'V-20111222-4', 2, 3, 4, CAST('2026-11-05' AS date), N'09:30', 2, N'Daniel Torres', N'Nomina afiliada', 8000.00, N'MASIVA', N'ana.torres@example.com', CAST(1 AS bit), 11, CAST('2026-11-05' AS date)),
    -- Mesa de cambio
    (CAST(202611012 AS bigint), N'J-31000222-5', 3, 1, 1, CAST('2026-11-30' AS date), N'08:30', 4, N'Ana Express', N'Consulta mesa de cambio', 22000.00, N'MANUAL', N'ana.torres@example.com', CAST(0 AS bit), 12, CAST('2026-11-22' AS date)),
    (CAST(202611013 AS bigint), N'J-30111222-3', 3, 2, 3, CAST('2026-11-23' AS date), N'13:00', 1, N'Marta Rivas', N'Propuesta divisas Alimentos', 60000.00, N'MANUAL', N'ana.torres@example.com', CAST(0 AS bit), 13, CAST('2026-11-17' AS date)),
    (CAST(202611014 AS bigint), N'V-14555666-7', 3, 3, 4, CAST('2026-11-03' AS date), N'12:00', 3, N'Carmen Delgado', N'Operacion mesa concretada', 3500.00, N'MANUAL', N'ana.torres@example.com', CAST(1 AS bit), 14, CAST('2026-11-03' AS date)),
    (CAST(202611015 AS bigint), N'V-19884556-1', 2, 2, 2, CAST('2026-11-26' AS date), N'10:30', 1, N'Valeria Gomez', N'Seguimiento nomina Valeria', 7000.00, N'MANUAL', N'ana.torres@example.com', CAST(0 AS bit), 15, CAST('2026-11-19' AS date))
) AS v(
    NRO_PER, ID_CLTE, ID_ACCION_COMERC, ID_STATUS, ID_STATUS_ESP, FCH_CITA, HH_CITA, ID_TIPO_CONTACTO,
    NOM_CONTACTO, COMENT, MTO_OPORT, TIPO_CARGA, NOM_OFICIAL, INDIC_OPORT_CONCRETA_EFECT, ID_REG, FCH_PROC
)
WHERE NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_FORM_ACCION_COMERCIAL t WHERE t.ID_REG = v.ID_REG
);
GO

-- Alinear secuencia si existe
IF OBJECT_ID(N'GesCom.SEQ_FORM_ACCION_COMERCIAL_ID_REG', N'SO') IS NOT NULL
BEGIN
    DECLARE @maxId int = (SELECT ISNULL(MAX(ID_REG), 0) FROM GesCom.INT_NEG_FORM_ACCION_COMERCIAL);
    DECLARE @sql nvarchar(200) = N'ALTER SEQUENCE GesCom.SEQ_FORM_ACCION_COMERCIAL_ID_REG RESTART WITH ' + CAST(@maxId + 1 AS nvarchar(20));
    EXEC(@sql);
END
GO

SELECT 'clientes_ana' AS metric, COUNT(*) AS n
FROM GesCom.INT_NEG_PERFIL_CLTE_MERCANTIL WHERE CARNET_OFICIAL = N'OF-10421'
UNION ALL
SELECT 'forms_ana', COUNT(*)
FROM GesCom.INT_NEG_FORM_ACCION_COMERCIAL WHERE NOM_OFICIAL = N'ana.torres@example.com';
GO
