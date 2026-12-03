"""Generate SQL seed from GesCom_datos_prueba.xlsx remapped to Ana Torres / 2026-11."""

from __future__ import annotations

from calendar import monthrange
from datetime import date, datetime
from pathlib import Path

import openpyxl

XLSX = Path(r"C:\Users\alexa\Downloads\GesCom_datos_prueba.xlsx")
OUT = Path(__file__).with_name("seed-from-excel.sql")

CARNET = "OF-10421"
NOM = "Ana Torres"
# RN-055 / RN-036: formularios.NOM_OFICIAL debe ser el correo del actor para PATCH.
NOM_FORM = "ana.torres@example.com"

STATUS_MAP = {1: 1, 2: 2, 3: 4, 4: 3}
STATUS_ESP_MAP = {101: 1, 201: 2, 202: 3, 301: 5, 401: 4}
ACCION_MAP = {1: 4, 2: 1, 3: 3, 4: 6, 5: 5}


def sql_str(v) -> str:
    if v is None:
        return "NULL"
    return "N'" + str(v).replace("'", "''") + "'"


def sql_bit(v) -> str:
    if v is None:
        return "NULL"
    return "CAST(1 AS bit)" if int(v) else "CAST(0 AS bit)"


def sql_num(v) -> str:
    if v is None:
        return "NULL"
    if isinstance(v, float):
        return str(v)
    return str(v)


def to_nov(dt):
    if dt is None:
        return None
    if isinstance(dt, datetime):
        d = dt
    elif isinstance(dt, date):
        d = datetime(dt.year, dt.month, dt.day)
    else:
        return None
    day = min(d.day, monthrange(2026, 11)[1])
    return d.replace(year=2026, month=11, day=day)


def sql_date(dt) -> str:
    d = to_nov(dt)
    if d is None:
        return "NULL"
    return f"CAST('{d.date().isoformat()}' AS date)"


def sql_dt(dt) -> str:
    d = to_nov(dt)
    if d is None:
        return "NULL"
    return f"CAST('{d.strftime('%Y-%m-%dT%H:%M:%S')}' AS datetime2)"


def sql_hh(v) -> str:
    if v is None:
        return "NULL"
    return sql_str(str(v)[:5])


def dict_rows(wb, sheet: str) -> list[dict]:
    ws = wb[sheet]
    data = list(ws.iter_rows(values_only=True))
    headers = list(data[0])
    return [{headers[i]: r[i] for i in range(len(headers))} for r in data[1:]]


def main() -> None:
    wb = openpyxl.load_workbook(XLSX, data_only=True)
    lines: list[str] = []
    A = lines.append

    A("USE dbintnegocios_dev;")
    A("GO")
    A("/* Seed from GesCom_datos_prueba.xlsx — Ana Torres OF-10421, periodo 2026-11 */")
    A("GO")

    A("INSERT INTO GesCom.INT_NEG_DIM_GRUPO_ECONOMICO (COD_GRUPO, NOM_GRUPO, FCH_ACTUALIZ)")
    A("SELECT v.COD_GRUPO, v.NOM_GRUPO, v.FCH_ACTUALIZ FROM (VALUES")
    vals = [
        f"    (N'{r['COD_GRUPO']}', {sql_str(r['NOM_GRUPO'])}, {sql_date(r['FCH_ACTUALIZ'])})"
        for r in dict_rows(wb, "02_DIM_GRUPO_ECONOMICO")
    ]
    A(",\n".join(vals))
    A(") AS v(COD_GRUPO, NOM_GRUPO, FCH_ACTUALIZ)")
    A("WHERE NOT EXISTS (SELECT 1 FROM GesCom.INT_NEG_DIM_GRUPO_ECONOMICO t WHERE t.COD_GRUPO = v.COD_GRUPO);")
    A("GO")

    A("INSERT INTO GesCom.INT_NEG_DIM_MEGA_GRUPO_ECONOMICO (COD_MEGA_GRUPO, NOM_MEGA_GRUPO, FCH_ACTUALIZ)")
    A("SELECT v.COD_MEGA_GRUPO, v.NOM_MEGA_GRUPO, v.FCH_ACTUALIZ FROM (VALUES")
    vals = [
        f"    (N'{r['COD_MEGA_GRUPO']}', {sql_str(r['NOM_MEGA_GRUPO'])}, {sql_date(r['FCH_ACTUALIZ'])})"
        for r in dict_rows(wb, "04_DIM_MEGA_GRUPO_ECONOMICO")
    ]
    A(",\n".join(vals))
    A(") AS v(COD_MEGA_GRUPO, NOM_MEGA_GRUPO, FCH_ACTUALIZ)")
    A(
        "WHERE NOT EXISTS (SELECT 1 FROM GesCom.INT_NEG_DIM_MEGA_GRUPO_ECONOMICO t WHERE t.COD_MEGA_GRUPO = v.COD_MEGA_GRUPO);"
    )
    A("GO")

    A("INSERT INTO GesCom.INT_NEG_DIM_ACCION_COMERC (ID_ACCION_COMERC, TIPO_PRODUC_GRAL, ACCION_COMERC, NRO_REPT_CAMP, FCH_ULT_ACTUALIZ)")
    A("SELECT v.ID_ACCION_COMERC, v.TIPO_PRODUC_GRAL, v.ACCION_COMERC, v.NRO_REPT_CAMP, v.FCH_ULT_ACTUALIZ FROM (VALUES")
    A("    (4, N'Cuenta', N'Incrementar saldo de cuenta corriente', 1, CAST('2026-11-01' AS date)),")
    A("    (5, N'Tarjeta de credito', N'Operativo de TDC', 1, CAST('2026-11-01' AS date)),")
    A("    (6, N'Cuenta', N'Incrementar saldo de cuenta de ahorro', 1, CAST('2026-11-01' AS date))")
    A(") AS v(ID_ACCION_COMERC, TIPO_PRODUC_GRAL, ACCION_COMERC, NRO_REPT_CAMP, FCH_ULT_ACTUALIZ)")
    A(
        "WHERE NOT EXISTS (SELECT 1 FROM GesCom.INT_NEG_DIM_ACCION_COMERC t WHERE t.ID_ACCION_COMERC = v.ID_ACCION_COMERC);"
    )
    A("GO")

    A("INSERT INTO GesCom.INT_NEG_DIM_TIPO_CONTACTO (ID_TIPO_CONTACTO, TIPO_CONTACTO, FCH_ULT_ACTUALIZ)")
    A("SELECT 5, N'Mensaje de Texto', CAST('2026-11-01' AS date)")
    A("WHERE NOT EXISTS (SELECT 1 FROM GesCom.INT_NEG_DIM_TIPO_CONTACTO WHERE ID_TIPO_CONTACTO = 5);")
    A("GO")

    A("INSERT INTO GesCom.INT_NEG_DIM_HH (ID_HH, HH, FCH_ULT_ACTUALIZ)")
    A("SELECT v.ID_HH, v.HH, v.FCH_ULT_ACTUALIZ FROM (VALUES")
    vals = []
    for r in dict_rows(wb, "03_DIM_HH"):
        hh = str(r["HH"])[:5] if r["HH"] else "08:00"
        vals.append(f"    ({int(r['ID_HH'])}, {sql_str(hh)}, CAST('2026-11-01' AS date))")
    A(",\n".join(vals))
    A(") AS v(ID_HH, HH, FCH_ULT_ACTUALIZ)")
    A("WHERE NOT EXISTS (SELECT 1 FROM GesCom.INT_NEG_DIM_HH t WHERE t.ID_HH = v.ID_HH);")
    A("GO")

    A(
        "INSERT INTO GesCom.INT_NEG_DIM_OFICIAL (CARNET_OFICIAL, CORREO, NOM_OFICIAL, DESCRIP_COD_SEG, COD_UNIDAD, NOM_UNIDAD, FCH_ACTUALIZ)"
    )
    A(
        "SELECT v.CARNET_OFICIAL, v.CORREO, v.NOM_OFICIAL, v.DESCRIP_COD_SEG, v.COD_UNIDAD, v.NOM_UNIDAD, v.FCH_ACTUALIZ FROM (VALUES"
    )
    vals = [
        f"    ({sql_str(r['CARNET_OFICIAL'])}, {sql_str(r['CORREO'])}, {sql_str(r['NOM_OFICIAL'])}, "
        f"{sql_str(r['DESCRIP_COD_SEG'])}, {sql_num(r['COD_UNIDAD'])}, {sql_str(r['NOM_UNIDAD'])}, "
        f"{sql_date(r['FCH_ACTUALIZ'])})"
        for r in dict_rows(wb, "05_DIM_OFICIAL")
    ]
    A(",\n".join(vals))
    A(") AS v(CARNET_OFICIAL, CORREO, NOM_OFICIAL, DESCRIP_COD_SEG, COD_UNIDAD, NOM_UNIDAD, FCH_ACTUALIZ)")
    A(
        "WHERE NOT EXISTS (SELECT 1 FROM GesCom.INT_NEG_DIM_OFICIAL t WHERE t.CARNET_OFICIAL = v.CARNET_OFICIAL);"
    )
    A("GO")

    A(
        """INSERT INTO GesCom.INT_NEG_BD_CLIENTE (
    ID_CLTE, TIPO_CLTE, NOM_CLTE, COD_GRUPO, COD_MEGA_GRUPO, NOM_OFICIAL,
    CLASIF_SISTEMATICA, DESCRIP_COD_SEG, DESCRIP_COD_SUBSEG, COD_OFIC,
    DESCRIP_OFIC_CLUSTER, DESCRIP_REGION, FCH_ACTUALIZ
)
SELECT v.ID_CLTE, v.TIPO_CLTE, v.NOM_CLTE, v.COD_GRUPO, v.COD_MEGA_GRUPO, v.NOM_OFICIAL,
    v.CLASIF_SISTEMATICA, v.DESCRIP_COD_SEG, v.DESCRIP_COD_SUBSEG, v.COD_OFIC,
    v.DESCRIP_OFIC_CLUSTER, v.DESCRIP_REGION, v.FCH_ACTUALIZ
FROM (VALUES"""
    )
    vals = []
    for r in dict_rows(wb, "10_BD_CLIENTE"):
        cg = f"N'{r['COD_GRUPO']}'" if r["COD_GRUPO"] is not None else "NULL"
        cm = f"N'{r['COD_MEGA_GRUPO']}'" if r["COD_MEGA_GRUPO"] is not None else "NULL"
        vals.append(
            f"    ({sql_str(r['ID_CLTE'])}, {sql_str(r['TIPO_CLTE'])}, {sql_str(r['NOM_CLTE'])}, {cg}, {cm}, {sql_str(NOM)}, "
            f"{sql_str(r['CLASIF_SISTEMATICA'])}, {sql_str(r['DESCRIP_COD_SEG'])}, {sql_str(r['DESCRIP_COD_SUBSEG'])}, "
            f"{sql_num(r['COD_OFIC'])}, {sql_str(r['DESCRIP_OFIC_CLUSTER'])}, {sql_str(r['DESCRIP_REGION'])}, "
            f"{sql_date(r['FCH_ACTUALIZ'])})"
        )
    A(",\n".join(vals))
    A(
        """) AS v(
    ID_CLTE, TIPO_CLTE, NOM_CLTE, COD_GRUPO, COD_MEGA_GRUPO, NOM_OFICIAL,
    CLASIF_SISTEMATICA, DESCRIP_COD_SEG, DESCRIP_COD_SUBSEG, COD_OFIC,
    DESCRIP_OFIC_CLUSTER, DESCRIP_REGION, FCH_ACTUALIZ
)
WHERE NOT EXISTS (SELECT 1 FROM GesCom.INT_NEG_BD_CLIENTE t WHERE t.ID_CLTE = v.ID_CLTE);
GO"""
    )

    A(
        """INSERT INTO GesCom.INT_NEG_PERFIL_CLTE_MERCANTIL (
    ID_CLTE, TIPO_CLTE, INDIC_RFM, CARNET_OFICIAL, NOM_OFICIAL, COD_ACTIV_ECON_CIIU3, DESCRIP_COD_ACTIV_ECON_CIIU3,
    FCH_NACIM, EDAD, SEXO, EDO_CIVIL, PAIS_NACIM, NAC, NIVEL_EDUC, PROF, NRO_HIJO, HOBBY,
    NOM_EMP_TRABAJO, NOM_CARGO_EMP_TRABAJO, COM, INDIC_ACTIV, INDIC_MELE, INDIC_MELP, FCH_INIC_REL,
    INDIC_AUTORIZ_PCLC, ID_TIPO_CONTACTO_PREFER, INDIC_CLTE_NOMDO, VOL_NEG, VTA_ULT_MM,
    CANT_PRODUC_CLTE_CROSSSELING, DIRECC_SITIO_WEB, OBSERV, FCH_ULT_ACTUALIZ
)
SELECT
    v.ID_CLTE, v.TIPO_CLTE, v.INDIC_RFM, v.CARNET_OFICIAL, v.NOM_OFICIAL, v.COD_ACTIV_ECON_CIIU3, v.DESCRIP_COD_ACTIV_ECON_CIIU3,
    v.FCH_NACIM, v.EDAD, v.SEXO, v.EDO_CIVIL, v.PAIS_NACIM, v.NAC, v.NIVEL_EDUC, v.PROF, v.NRO_HIJO, v.HOBBY,
    v.NOM_EMP_TRABAJO, v.NOM_CARGO_EMP_TRABAJO, v.COM, v.INDIC_ACTIV, v.INDIC_MELE, v.INDIC_MELP, v.FCH_INIC_REL,
    v.INDIC_AUTORIZ_PCLC, v.ID_TIPO_CONTACTO_PREFER, v.INDIC_CLTE_NOMDO, v.VOL_NEG, v.VTA_ULT_MM,
    v.CANT_PRODUC_CLTE_CROSSSELING, v.DIRECC_SITIO_WEB, v.OBSERV, v.FCH_ULT_ACTUALIZ
FROM (VALUES"""
    )
    vals = []
    for r in dict_rows(wb, "18_PERFIL_CLTE_MERCANTIL"):
        prefer = r["ID_TIPO_CONTACTO_PREFER"]
        observ = r["NOTA_COMPLE_UNO"] or r["OBSERV"] or "Excel GesCom prueba"
        vals.append(
            f"    ({sql_str(r['ID_CLTE'])}, {sql_str(r['TIPO_CLTE'])}, {sql_str(r['INDIC_RFM'])}, {sql_str(CARNET)}, {sql_str(NOM)}, "
            f"{sql_str(r['COD_ACTIV_ECON_CIIU3'])}, {sql_str(r['DESCRIP_COD_ACTIV_ECON_CIIU3'])}, "
            f"{sql_date(r['FCH_NACIM'])}, {sql_num(r['EDAD'])}, {sql_str(r['SEXO'])}, {sql_str(r['EDO_CIVIL'])}, "
            f"{sql_str(r['PAIS_NACIM'])}, {sql_str(r['NAC'])}, {sql_str(r['NIVEL_EDUC'])}, {sql_str(r['PROF'])}, "
            f"{sql_num(r['NRO_HIJO'])}, {sql_str(r['HOBBY'])}, {sql_str(r['NOM_EMP_TRABAJO'])}, {sql_str(r['NOM_CARGO_EMP_TRABAJO'])}, "
            f"{sql_str(r['COM'])}, {sql_str(r['INDIC_ACTIV'])}, {sql_bit(r['INDIC_MELE'])}, {sql_bit(r['INDIC_MELP'])}, "
            f"{sql_date(r['FCH_INIC_REL'])}, {sql_bit(r['INDIC_AUTORIZ_PCLC'])}, {sql_num(prefer)}, {sql_bit(r['INDIC_CLTE_NOMDO'])}, "
            f"{sql_num(r['VOL_NEG'])}, {sql_num(r['VTA_ULT_MM'])}, {sql_num(r['CANT_PRODUC_CLTE_CROSSSELING'])}, "
            f"{sql_str(r['DIRECC_SITIO_WEB'])}, {sql_str(observ)}, {sql_date(r['FCH_ULT_ACTUALIZ'])})"
        )
    A(",\n".join(vals))
    A(
        """) AS v(
    ID_CLTE, TIPO_CLTE, INDIC_RFM, CARNET_OFICIAL, NOM_OFICIAL, COD_ACTIV_ECON_CIIU3, DESCRIP_COD_ACTIV_ECON_CIIU3,
    FCH_NACIM, EDAD, SEXO, EDO_CIVIL, PAIS_NACIM, NAC, NIVEL_EDUC, PROF, NRO_HIJO, HOBBY,
    NOM_EMP_TRABAJO, NOM_CARGO_EMP_TRABAJO, COM, INDIC_ACTIV, INDIC_MELE, INDIC_MELP, FCH_INIC_REL,
    INDIC_AUTORIZ_PCLC, ID_TIPO_CONTACTO_PREFER, INDIC_CLTE_NOMDO, VOL_NEG, VTA_ULT_MM,
    CANT_PRODUC_CLTE_CROSSSELING, DIRECC_SITIO_WEB, OBSERV, FCH_ULT_ACTUALIZ
)
WHERE NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_PERFIL_CLTE_MERCANTIL t WHERE t.ID_CLTE = v.ID_CLTE AND t.CARNET_OFICIAL = v.CARNET_OFICIAL
);
GO"""
    )

    A(
        "INSERT INTO GesCom.INT_NEG_CONTACTO_CLTE (ID_CLTE, TIPO_CLTE, TIPO_REL, ID_RELAC, NOM_RELAC, TIPO_CONTACTO, CATEG_CONTACTO, CATEG_CONTACTO_DET, FCH_ULT_ACTUALIZ)"
    )
    A(
        "SELECT v.ID_CLTE, v.TIPO_CLTE, v.TIPO_REL, v.ID_RELAC, v.NOM_RELAC, v.TIPO_CONTACTO, v.CATEG_CONTACTO, v.CATEG_CONTACTO_DET, v.FCH_ULT_ACTUALIZ FROM (VALUES"
    )
    vals = []
    synth = 0
    for r in dict_rows(wb, "12_CONTACTO_CLTE"):
        id_rel = r["ID_RELAC"]
        if id_rel is None:
            synth += 1
            id_rel = f"V98SYNTH{synth:02d}"
        nom = r["NOM_RELAC"] or f"Contacto {r['ID_CLTE']}"
        det = r["CATEG_CONTACTO_DET"]
        if det is not None and not isinstance(det, str):
            det = str(int(det)) if isinstance(det, float) and det == int(det) else str(det)
        vals.append(
            f"    ({sql_str(r['ID_CLTE'])}, {sql_str(r['TIPO_CLTE'])}, {sql_str(r['TIPO_REL'])}, {sql_str(id_rel)}, {sql_str(nom)}, "
            f"{sql_str(r['TIPO_CONTACTO'])}, {sql_str(r['CATEG_CONTACTO'])}, {sql_str(det)}, {sql_date(r['FCH_ULT_ACTUALIZ'])})"
        )
    A(",\n".join(vals))
    A(
        ") AS v(ID_CLTE, TIPO_CLTE, TIPO_REL, ID_RELAC, NOM_RELAC, TIPO_CONTACTO, CATEG_CONTACTO, CATEG_CONTACTO_DET, FCH_ULT_ACTUALIZ)"
    )
    A(
        "WHERE NOT EXISTS (SELECT 1 FROM GesCom.INT_NEG_CONTACTO_CLTE t WHERE t.ID_CLTE = v.ID_CLTE AND t.ID_RELAC = v.ID_RELAC);"
    )
    A("GO")

    A(
        """INSERT INTO GesCom.INT_NEG_CLTE_PRODUC (
    ID_CLTE, TIPO_CLTE, COD_TIPO_PRODUC, CATEG_PRODUC, NOM_PRODUC, AFILI_PRODUC, USO_PRODUC, FCH_APER,
    MTO_LIM_CDTO_OTORG, MTO_LIM_CDTO_USADO, FCH_VCTO_CDTO, FCH_RENOV_CDTO, FCH_COBRO_CDTO,
    INDIC_MORA_CATIGO_CDTO, INDIC_LIM_TDC_PREMIUM, INDIC_TDC_INTERNAC, FCH_ULT_ACTUALIZ
)
SELECT
    v.ID_CLTE, v.TIPO_CLTE, v.COD_TIPO_PRODUC, v.CATEG_PRODUC, v.NOM_PRODUC, v.AFILI_PRODUC, v.USO_PRODUC, v.FCH_APER,
    v.MTO_LIM_CDTO_OTORG, v.MTO_LIM_CDTO_USADO, v.FCH_VCTO_CDTO, v.FCH_RENOV_CDTO, v.FCH_COBRO_CDTO,
    v.INDIC_MORA_CATIGO_CDTO, v.INDIC_LIM_TDC_PREMIUM, v.INDIC_TDC_INTERNAC, v.FCH_ULT_ACTUALIZ
FROM (VALUES"""
    )
    vals = []
    for r in dict_rows(wb, "11_CLTE_PRODUC"):
        vals.append(
            f"    ({sql_str(r['ID_CLTE'])}, {sql_str(r['TIPO_CLTE'])}, {sql_str(r['COD_TIPO_PRODUC'])}, {sql_str(r['CATEG_PRODUC'])}, "
            f"{sql_str(r['NOM_PRODUC'])}, {sql_bit(r['AFILI_PRODUC'])}, {sql_bit(r['USO_PRODUC'])}, {sql_date(r['FCH_APER'])}, "
            f"{sql_num(r['MTO_LIM_CDTO_OTORG'])}, {sql_num(r['MTO_LIM_CDTO_USADO'])}, {sql_date(r['FCH_VCTO_CDTO'])}, "
            f"{sql_date(r['FCH_RENOV_CDTO'])}, {sql_date(r['FCH_COBRO_CDTO'])}, {sql_bit(r['INDIC_MORA_CATIGO_CDTO'])}, "
            f"{sql_bit(r['INDIC_LIM_TDC_PREMIUM'])}, {sql_bit(r['INDIC_TDC_INTERNAC'])}, {sql_date(r['FCH_ULT_ACTUALIZ'])})"
        )
    A(",\n".join(vals))
    A(
        """) AS v(
    ID_CLTE, TIPO_CLTE, COD_TIPO_PRODUC, CATEG_PRODUC, NOM_PRODUC, AFILI_PRODUC, USO_PRODUC, FCH_APER,
    MTO_LIM_CDTO_OTORG, MTO_LIM_CDTO_USADO, FCH_VCTO_CDTO, FCH_RENOV_CDTO, FCH_COBRO_CDTO,
    INDIC_MORA_CATIGO_CDTO, INDIC_LIM_TDC_PREMIUM, INDIC_TDC_INTERNAC, FCH_ULT_ACTUALIZ
)
WHERE NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_CLTE_PRODUC t
    WHERE t.ID_CLTE = v.ID_CLTE AND ISNULL(t.COD_TIPO_PRODUC,'') = ISNULL(v.COD_TIPO_PRODUC,'') AND t.NOM_PRODUC = v.NOM_PRODUC
);
GO"""
    )

    A(
        """INSERT INTO GesCom.INT_NEG_FORM_ACCION_COMERCIAL (
    NRO_PER, ID_CLTE, ID_ACCION_COMERC, ID_STATUS, ID_STATUS_ESP, FCH_CITA, HH_CITA, ID_TIPO_CONTACTO,
    NOM_CONTACTO, COMENT, MTO_OPORT, TIPO_CARGA, NOM_OFICIAL, INDIC_OPORT_CONCRETA_EFECT, ID_REG, FCH_PROC
)
SELECT
    v.NRO_PER, v.ID_CLTE, v.ID_ACCION_COMERC, v.ID_STATUS, v.ID_STATUS_ESP, v.FCH_CITA, v.HH_CITA, v.ID_TIPO_CONTACTO,
    v.NOM_CONTACTO, v.COMENT, v.MTO_OPORT, v.TIPO_CARGA, v.NOM_OFICIAL, v.INDIC_OPORT_CONCRETA_EFECT, v.ID_REG, v.FCH_PROC
FROM (VALUES"""
    )
    vals = []
    for r in dict_rows(wb, "14_FORM_ACCION_COMERCIAL"):
        st = STATUS_MAP[int(r["ID_STATUS"])]
        se = STATUS_ESP_MAP.get(int(r["ID_STATUS_ESP"])) if r["ID_STATUS_ESP"] is not None else None
        ac = ACCION_MAP[int(r["ID_ACCION_COMERC"])]
        tc = int(r["ID_TIPO_CONTACTO"]) if r["ID_TIPO_CONTACTO"] is not None else None
        nro = int(f"202611{int(r['ID_REG']) % 1000:03d}")
        carga = str(r["TIPO_CARGA"] or "MANUAL").upper()
        if carga == "INDIVIDUAL":
            carga = "MANUAL"
        vals.append(
            f"    (CAST({nro} AS bigint), {sql_str(r['ID_CLTE'])}, {ac}, {st}, {sql_num(se)}, {sql_date(r['FCH_CITA'])}, "
            f"{sql_hh(r['HH_CITA'])}, {sql_num(tc)}, {sql_str(r['NOM_CONTACTO'])}, {sql_str(r['COMENT'])}, "
            f"{sql_num(r['MTO_OPORT'])}, {sql_str(carga)}, {sql_str(NOM_FORM)}, {sql_bit(r['INDIC_OPORT_CONCRETA_EFECT'])}, "
            f"{int(r['ID_REG'])}, {sql_date(r['FCH_PROC'])})"
        )
    A(",\n".join(vals))
    A(
        """) AS v(
    NRO_PER, ID_CLTE, ID_ACCION_COMERC, ID_STATUS, ID_STATUS_ESP, FCH_CITA, HH_CITA, ID_TIPO_CONTACTO,
    NOM_CONTACTO, COMENT, MTO_OPORT, TIPO_CARGA, NOM_OFICIAL, INDIC_OPORT_CONCRETA_EFECT, ID_REG, FCH_PROC
)
WHERE NOT EXISTS (SELECT 1 FROM GesCom.INT_NEG_FORM_ACCION_COMERCIAL t WHERE t.ID_REG = v.ID_REG);
GO"""
    )

    A(
        """INSERT INTO GesCom.INT_NEG_FORM_ACCION_COMERC_BITACORA (
    NRO_PER, ID_CLTE, ID_ACCION_COMERC, ID_STATUS, ID_STATUS_ESP, FCH_CITA, HH_CITA, ID_TIPO_CONTACTO,
    NOM_CONTACTO, COMENT, MTO_OPORT, TIPO_CARGA, NOM_OFICIAL, INDIC_OPORT_CONCRETA_EFECT, FCH_PROC, FCH_HH_ACTUALIZ
)
SELECT
    v.NRO_PER, v.ID_CLTE, v.ID_ACCION_COMERC, v.ID_STATUS, v.ID_STATUS_ESP, v.FCH_CITA, v.HH_CITA, v.ID_TIPO_CONTACTO,
    v.NOM_CONTACTO, v.COMENT, v.MTO_OPORT, v.TIPO_CARGA, v.NOM_OFICIAL, v.INDIC_OPORT_CONCRETA_EFECT, v.FCH_PROC, v.FCH_HH_ACTUALIZ
FROM (VALUES"""
    )
    vals = []
    for r in dict_rows(wb, "15_FORM_ACCION_COMERC_BITACORA"):
        st = STATUS_MAP[int(r["ID_STATUS"])]
        se = STATUS_ESP_MAP.get(int(r["ID_STATUS_ESP"])) if r["ID_STATUS_ESP"] is not None else None
        ac = ACCION_MAP[int(r["ID_ACCION_COMERC"])]
        tc = int(r["ID_TIPO_CONTACTO"]) if r["ID_TIPO_CONTACTO"] is not None else None
        nro = int(f"202611{int(r['ID_REG']) % 1000:03d}")
        carga = str(r["TIPO_CARGA"] or "MANUAL").upper()
        if carga == "INDIVIDUAL":
            carga = "MANUAL"
        vals.append(
            f"    (CAST({nro} AS bigint), {sql_str(r['ID_CLTE'])}, {ac}, {st}, {sql_num(se)}, {sql_date(r['FCH_CITA'])}, "
            f"{sql_hh(r['HH_CITA'])}, {sql_num(tc)}, {sql_str(r['NOM_CONTACTO'])}, {sql_str(r['COMENT'])}, "
            f"{sql_num(r['MTO_OPORT'])}, {sql_str(carga)}, {sql_str(NOM_FORM)}, {sql_bit(r['INDIC_OPORT_CONCRETA_EFECT'])}, "
            f"{sql_date(r['FCH_PROC'])}, {sql_dt(r['FCH_HH_ACTUALIZ'])})"
        )
    A(",\n".join(vals))
    A(
        """) AS v(
    NRO_PER, ID_CLTE, ID_ACCION_COMERC, ID_STATUS, ID_STATUS_ESP, FCH_CITA, HH_CITA, ID_TIPO_CONTACTO,
    NOM_CONTACTO, COMENT, MTO_OPORT, TIPO_CARGA, NOM_OFICIAL, INDIC_OPORT_CONCRETA_EFECT, FCH_PROC, FCH_HH_ACTUALIZ
)
WHERE NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_FORM_ACCION_COMERC_BITACORA t
    WHERE t.NRO_PER = v.NRO_PER AND t.ID_CLTE = v.ID_CLTE AND t.COMENT = v.COMENT
);
GO"""
    )

    A(
        "INSERT INTO GesCom.INT_NEG_GESTION_MENSUAL_VISITA (ID_VISITA, COD_GRUPO, INDIC_AGENDA, ID_TIPO_CONTACTO, FCH_HH_VISITA, INDIC_VISITA, FCH_ACT_ACTUALIZ)"
    )
    A(
        "SELECT v.ID_VISITA, v.COD_GRUPO, v.INDIC_AGENDA, v.ID_TIPO_CONTACTO, v.FCH_HH_VISITA, v.INDIC_VISITA, v.FCH_ACT_ACTUALIZ FROM (VALUES"
    )
    vals = []
    for r in dict_rows(wb, "08_GESTION_MENSUAL_VISITA"):
        vid = int(r["ID_VISITA"]) + 100
        cg = f"N'{r['COD_GRUPO']}'" if r["COD_GRUPO"] is not None else "NULL"
        vals.append(
            f"    ({vid}, {cg}, {sql_bit(r['INDIC_AGENDA'])}, {sql_num(r['ID_TIPO_CONTACTO'])}, {sql_dt(r['FCH_HH_VISITA'])}, "
            f"{sql_bit(r['INDIC_VISITA'])}, {sql_date(r['FCH_ACT_ACTUALIZ'])})"
        )
    A(",\n".join(vals))
    A(") AS v(ID_VISITA, COD_GRUPO, INDIC_AGENDA, ID_TIPO_CONTACTO, FCH_HH_VISITA, INDIC_VISITA, FCH_ACT_ACTUALIZ)")
    A(
        "WHERE NOT EXISTS (SELECT 1 FROM GesCom.INT_NEG_GESTION_MENSUAL_VISITA t WHERE t.ID_VISITA = v.ID_VISITA);"
    )
    A("GO")

    A(
        "INSERT INTO GesCom.INT_NEG_GESTION_MENSUAL_VISITA_HIST (ID_VISITA, COD_GRUPO, INDIC_AGENDA, ID_TIPO_CONTACTO, FCH_HH_VISITA, INDIC_VISITA, FCH_CARGA)"
    )
    A(
        "SELECT v.ID_VISITA, v.COD_GRUPO, v.INDIC_AGENDA, v.ID_TIPO_CONTACTO, v.FCH_HH_VISITA, v.INDIC_VISITA, v.FCH_CARGA FROM (VALUES"
    )
    vals = []
    for r in dict_rows(wb, "16_GESTION_MENSUAL_VISITA_HIST"):
        vid = int(r["ID_VISITA"]) + 100
        cg = f"N'{r['COD_GRUPO']}'" if r["COD_GRUPO"] is not None else "NULL"
        vals.append(
            f"    ({vid}, {cg}, {sql_bit(r['INDIC_AGENDA'])}, {sql_num(r['ID_TIPO_CONTACTO'])}, {sql_dt(r['FCH_HH_VISITA'])}, "
            f"{sql_bit(r['INDIC_VISITA'])}, {sql_date(r['FCH_CARGA'])})"
        )
    A(",\n".join(vals))
    A(") AS v(ID_VISITA, COD_GRUPO, INDIC_AGENDA, ID_TIPO_CONTACTO, FCH_HH_VISITA, INDIC_VISITA, FCH_CARGA)")
    A(
        "WHERE NOT EXISTS (SELECT 1 FROM GesCom.INT_NEG_GESTION_MENSUAL_VISITA_HIST t WHERE t.ID_VISITA = v.ID_VISITA);"
    )
    A("GO")

    A(
        """INSERT INTO GesCom.INT_NEG_INTERACCION_FINANCIERA_CLTE (
    ID_CLTE, TIPO_CLTE, PERIODO, TIPO_OPER, TIPO_TRANSAC, MTO_BS, MTO_USD, FCH_ULT_ACTUALIZ
)
SELECT v.ID_CLTE, v.TIPO_CLTE, v.PERIODO, v.TIPO_OPER, v.TIPO_TRANSAC, v.MTO_BS, v.MTO_USD, v.FCH_ULT_ACTUALIZ
FROM (VALUES"""
    )
    vals = [
        f"    ({sql_str(r['ID_CLTE'])}, {sql_str(r['TIPO_CLTE'])}, {sql_date(r['PERIODO'])}, {sql_str(r['TIPO_OPER'])}, "
        f"{sql_str(r['TIPO_TRANSAC'])}, {sql_num(r['MTO_BS'])}, {sql_num(r['MTO_USD'])}, {sql_date(r['FCH_ULT_ACTUALIZ'])})"
        for r in dict_rows(wb, "17_INTERACCION_FINANCIERA_CLTE")
    ]
    A(",\n".join(vals))
    A(
        """) AS v(ID_CLTE, TIPO_CLTE, PERIODO, TIPO_OPER, TIPO_TRANSAC, MTO_BS, MTO_USD, FCH_ULT_ACTUALIZ)
WHERE NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_INTERACCION_FINANCIERA_CLTE t
    WHERE t.ID_CLTE = v.ID_CLTE AND t.PERIODO = v.PERIODO AND t.TIPO_OPER = v.TIPO_OPER AND t.TIPO_TRANSAC = v.TIPO_TRANSAC
);
GO"""
    )

    A(
        """INSERT INTO GesCom.INT_NEG_POSICION_DIARIA (
    ID_CLTE, TIPO_CLTE, COD_TIPO_PRODUC, TOTAL_PRODUC, BALANCE, SALDO_BS, SALDO_USD, FCH_ULT_ACTUALIZ
)
SELECT v.ID_CLTE, v.TIPO_CLTE, v.COD_TIPO_PRODUC, v.TOTAL_PRODUC, v.BALANCE, v.SALDO_BS, v.SALDO_USD, v.FCH_ULT_ACTUALIZ
FROM (VALUES"""
    )
    vals = [
        f"    ({sql_str(r['ID_CLTE'])}, {sql_str(r['TIPO_CLTE'])}, {sql_str(r['COD_TIPO_PRODUC'])}, {sql_num(r['TOTAL_PRODUC'])}, "
        f"{sql_str(r['BALANCE'])}, {sql_num(r['SALDO_BS'])}, {sql_num(r['SALDO_USD'])}, {sql_date(r['FCH_ULT_ACTUALIZ'])})"
        for r in dict_rows(wb, "19_POSICION_DIARIA")
    ]
    A(",\n".join(vals))
    A(
        """) AS v(ID_CLTE, TIPO_CLTE, COD_TIPO_PRODUC, TOTAL_PRODUC, BALANCE, SALDO_BS, SALDO_USD, FCH_ULT_ACTUALIZ)
WHERE NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_POSICION_DIARIA t
    WHERE t.ID_CLTE = v.ID_CLTE AND t.COD_TIPO_PRODUC = v.COD_TIPO_PRODUC AND t.BALANCE = v.BALANCE
);
GO"""
    )

    A(
        """INSERT INTO GesCom.INT_NEG_RESUMEN_FINANCIERO_CLTE (
    ID_CLTE, TIPO_CLTE, PERIODO, TIPO_RES_FNCRO, MTO_BS, MTO_USD, FCH_ULT_ACTUALIZ
)
SELECT v.ID_CLTE, v.TIPO_CLTE, v.PERIODO, v.TIPO_RES_FNCRO, v.MTO_BS, v.MTO_USD, v.FCH_ULT_ACTUALIZ
FROM (VALUES"""
    )
    vals = [
        f"    ({sql_str(r['ID_CLTE'])}, {sql_str(r['TIPO_CLTE'])}, {sql_date(r['PERIODO'])}, {sql_str(r['TIPO_RES_FNCRO'])}, "
        f"{sql_num(r['MTO_BS'])}, {sql_num(r['MTO_USD'])}, {sql_date(r['FCH_ULT_ACTUALIZ'])})"
        for r in dict_rows(wb, "20_RESUMEN_FINANCIERO_CLTE")
    ]
    A(",\n".join(vals))
    A(
        """) AS v(ID_CLTE, TIPO_CLTE, PERIODO, TIPO_RES_FNCRO, MTO_BS, MTO_USD, FCH_ULT_ACTUALIZ)
WHERE NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_RESUMEN_FINANCIERO_CLTE t
    WHERE t.ID_CLTE = v.ID_CLTE AND t.PERIODO = v.PERIODO AND t.TIPO_RES_FNCRO = v.TIPO_RES_FNCRO
);
GO"""
    )

    A(
        """INSERT INTO GesCom.INT_NEG_SISTEMA_FINANCIERO_BANCO (
    ID_CLTE, TIPO_CLTE, PERIODO, COD_BCO, NOM_BCO, TIPO_OPER, TIPO_TRANS, MTO_BS, MTO_USD, FCH_ULT_ACTUALIZ
)
SELECT v.ID_CLTE, v.TIPO_CLTE, v.PERIODO, v.COD_BCO, v.NOM_BCO, v.TIPO_OPER, v.TIPO_TRANS, v.MTO_BS, v.MTO_USD, v.FCH_ULT_ACTUALIZ
FROM (VALUES"""
    )
    vals = [
        f"    ({sql_str(r['ID_CLTE'])}, {sql_str(r['TIPO_CLTE'])}, {sql_date(r['PERIODO'])}, {sql_num(r['COD_BCO'])}, "
        f"{sql_str(r['NOM_BCO'])}, {sql_str(r['TIPO_OPER'])}, {sql_str(r['TIPO_TRANS'])}, {sql_num(r['MTO_BS'])}, "
        f"{sql_num(r['MTO_USD'])}, {sql_date(r['FCH_ULT_ACTUALIZ'])})"
        for r in dict_rows(wb, "21_SISTEMA_FINANCIERO_BANCO")
    ]
    A(",\n".join(vals))
    A(
        """) AS v(ID_CLTE, TIPO_CLTE, PERIODO, COD_BCO, NOM_BCO, TIPO_OPER, TIPO_TRANS, MTO_BS, MTO_USD, FCH_ULT_ACTUALIZ)
WHERE NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_SISTEMA_FINANCIERO_BANCO t
    WHERE t.ID_CLTE = v.ID_CLTE AND t.PERIODO = v.PERIODO AND t.COD_BCO = v.COD_BCO AND t.TIPO_OPER = v.TIPO_OPER
);
GO"""
    )

    A(
        """INSERT INTO GesCom.INT_NEG_PARETO_CLTE (ID_CLTE, TIPO_CLTE, PERIODO, TIPO_PARETO, INDIC_PARETO, FCH_ULT_ACTUALIZ)
SELECT v.ID_CLTE, v.TIPO_CLTE, v.PERIODO, v.TIPO_PARETO, v.INDIC_PARETO, v.FCH_ULT_ACTUALIZ
FROM (VALUES"""
    )
    vals = []
    for r in dict_rows(wb, "09_PARETO_CLTE"):
        idc = str(r["ID_CLTE"])
        if not (idc.startswith("J") or idc.startswith("V")):
            continue
        vals.append(
            f"    ({sql_str(idc)}, {sql_str(r['TIPO_CLTE'])}, {sql_date(r['PERIODO'])}, {sql_str(r['TIPO_PARETO'])}, "
            f"{sql_bit(r['INDIC_PARETO'])}, {sql_date(r['FCH_ULT_ACTUALIZ'])})"
        )
    A(",\n".join(vals))
    A(
        """) AS v(ID_CLTE, TIPO_CLTE, PERIODO, TIPO_PARETO, INDIC_PARETO, FCH_ULT_ACTUALIZ)
WHERE NOT EXISTS (
    SELECT 1 FROM GesCom.INT_NEG_PARETO_CLTE t WHERE t.ID_CLTE = v.ID_CLTE AND t.PERIODO = v.PERIODO
);
GO"""
    )

    A(
        """IF OBJECT_ID(N'GesCom.SEQ_FORM_ACCION_COMERCIAL_ID_REG', N'SO') IS NOT NULL
BEGIN
    DECLARE @maxId int = (SELECT ISNULL(MAX(ID_REG), 0) FROM GesCom.INT_NEG_FORM_ACCION_COMERCIAL);
    DECLARE @sql nvarchar(200) = N'ALTER SEQUENCE GesCom.SEQ_FORM_ACCION_COMERCIAL_ID_REG RESTART WITH ' + CAST(@maxId + 1 AS nvarchar(20));
    EXEC(@sql);
END
GO"""
    )

    A(
        """SELECT 'clientes_ana' AS metric, COUNT(*) AS n FROM GesCom.INT_NEG_PERFIL_CLTE_MERCANTIL WHERE CARNET_OFICIAL = N'OF-10421'
UNION ALL SELECT 'forms_ana', COUNT(*) FROM GesCom.INT_NEG_FORM_ACCION_COMERCIAL WHERE NOM_OFICIAL = N'ana.torres@example.com'
UNION ALL SELECT 'forms_excel', COUNT(*) FROM GesCom.INT_NEG_FORM_ACCION_COMERCIAL WHERE ID_REG BETWEEN 10001 AND 10005;
GO"""
    )

    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"Wrote {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
