# Modelo entidad–relación GesCom (limpio)

**Entregable principal para API:** [`modelo-er-gescom.sql`](modelo-er-gescom.sql) (DDL anotado + mapa ER + impacto).

**Para revisión API** · Fecha: 2026-12-07  
**DDL idéntico a:** `api/_extract/docker-azure-sql/init/modelo.clean.sql`  
**Bitácora:** `cambios.md` (raíz del repo)

Schema: `dbintnegocios_dev.GesCom` · Prefijo tablas: `INT_NEG_`

---

## Resumen para API

| | |
|--|--|
| Tablas totales | **21** (`DIM_HH` eliminada) |
| Núcleo Flutter / producto | **16** |
| Fuera de pantallas (ETL / opcional) | **5** — `PARETO`, `INTERACCION_FINANCIERA`, `RESUMEN_FINANCIERO`, `SISTEMA_FINANCIERO_BANCO`, `VISITA_HIST` |
| Status de producto | **1** Por Contactar · **2** En Proceso · **3** Negocio Logrado (status 4 Completado **eliminado**) |
| Oficial | Identidad = `CARNET_OFICIAL`; login = `CORREO` UNIQUE |
| Cartera | `PERFIL.CARNET_OFICIAL` → FK oficial (no nombre en cliente/perfil) |
| Form / bitácora | Dueño = `CARNET_OFICIAL`; denorm actor = **`CORREO`** (antes mal llamado `NOM_OFICIAL`) |
| Mega | Solo en `DIM_GRUPO.COD_MEGA_GRUPO` (nullable); **no** en cliente |
| PATCH gestión | Terna válida en `DIM_STATUS_ACCION_COMERCIAL` (`acción` × `status` × `esp`) |

### Impacto API a revisar

1. Form/bitácora: columna SQL `NOM_OFICIAL` → **`CORREO`** (entities / mappers / OpenAPI `nomOficial` operativo).
2. `PERFIL` / `BD_CLIENTE`: sin `NOM_OFICIAL` (display desde `DIM_OFICIAL`).
3. Sin `DIM_HH` ni endpoints `/dim-hh`.
4. Sin status `4` / esp `5` en dims y ternas; migrar filas FORM con 4 → 1+esp1.
5. Satélites con PK nuevas (contacto, produc, pareto, financieras).
6. Las 5 tablas “fuera de producto” pueden seguir en OpenAPI; Flutter no las usa.

---

## Diagrama ER — núcleo producto (16)

```mermaid
erDiagram
  DIM_MEGA ||--o{ DIM_GRUPO : "COD_MEGA (opt)"
  DIM_GRUPO ||--o{ BD_CLIENTE : "COD_GRUPO (opt)"
  DIM_GRUPO ||--o{ VISITA : "COD_GRUPO"
  DIM_OFICIAL ||--o{ PERFIL : "CARNET cartera"
  DIM_OFICIAL ||--o{ FORM : "CARNET dueño"
  DIM_OFICIAL ||--o{ BITACORA : "CARNET"
  BD_CLIENTE ||--|| PERFIL : "ID_CLTE"
  BD_CLIENTE ||--o{ FORM : "ID_CLTE"
  BD_CLIENTE ||--o{ BITACORA : "ID_CLTE"
  BD_CLIENTE ||--o{ CLTE_PRODUC : "ID_CLTE"
  BD_CLIENTE ||--o{ CONTACTO : "ID_CLTE"
  BD_CLIENTE ||--o{ POSICION : "ID_CLTE"
  DIM_ACCION ||--o{ FORM : "ID_ACCION"
  DIM_ACCION ||--o{ BITACORA : "ID_ACCION"
  DIM_ACCION ||--o{ TERNA : "ID_ACCION"
  DIM_STATUS ||--o{ STATUS_ESP : "ID_STATUS"
  DIM_STATUS ||--o{ FORM : "ID_STATUS"
  DIM_STATUS ||--o{ BITACORA : "ID_STATUS"
  STATUS_ESP ||--o{ FORM : "ID_STATUS_ESP"
  STATUS_ESP ||--o{ BITACORA : "ID_STATUS_ESP"
  STATUS_ESP ||--o{ TERNA : "status+esp"
  DIM_TIPO_CONTACTO ||--o{ FORM : "ID_TIPO"
  DIM_TIPO_CONTACTO ||--o{ BITACORA : "ID_TIPO"
  DIM_TIPO_CONTACTO ||--o{ VISITA : "ID_TIPO"

  DIM_MEGA {
    string COD_MEGA_GRUPO PK
    string NOM_MEGA_GRUPO
  }
  DIM_GRUPO {
    string COD_GRUPO PK
    string NOM_GRUPO
    string COD_MEGA_GRUPO FK "nullable"
  }
  DIM_OFICIAL {
    string CARNET_OFICIAL PK
    string CORREO UK
    string NOM_OFICIAL "display"
  }
  DIM_STATUS {
    int ID_STATUS PK
    string DESCRIP_STATUS
  }
  STATUS_ESP {
    int ID_STATUS_ESP PK
    int ID_STATUS FK
    string DESCRIP_STATUS_ESP
  }
  DIM_ACCION {
    int ID_ACCION_COMERC PK
    string ACCION_COMERC
  }
  TERNA {
    int ID_ACCION_COMERC PK
    int ID_STATUS PK
    int ID_STATUS_ESP PK
  }
  DIM_TIPO_CONTACTO {
    int ID_TIPO_CONTACTO PK
    string TIPO_CONTACTO
  }
  BD_CLIENTE {
    string ID_CLTE PK
    string NOM_CLTE
    string COD_GRUPO FK "nullable"
  }
  PERFIL {
    string ID_CLTE PK_FK
    string CARNET_OFICIAL FK "cartera"
  }
  FORM {
    int ID_REG PK
    string ID_CLTE FK
    int ID_ACCION_COMERC FK
    int ID_STATUS FK
    int ID_STATUS_ESP FK
    int ID_TIPO_CONTACTO FK
    string CARNET_OFICIAL FK
    string CORREO "denorm actor"
  }
  BITACORA {
    int ID_REG PK
    string ID_CLTE FK
    string CARNET_OFICIAL FK
    string CORREO
  }
  VISITA {
    int ID_VISITA PK
    string COD_GRUPO FK
    int ID_TIPO_CONTACTO FK
  }
  CLTE_PRODUC {
    string ID_CLTE PK
    string COD_TIPO_PRODUC PK
  }
  CONTACTO {
    string ID_CLTE PK
    string ID_RELAC PK
  }
  POSICION {
    string ID_CLTE PK
    string COD_TIPO_PRODUC PK
  }
```

---

## Diagrama ER — hojas fuera de producto (5)

Solo cuelgan de cliente o de visita; **nadie** del núcleo CRM depende de ellas.

```mermaid
erDiagram
  BD_CLIENTE ||--o{ PARETO : ID_CLTE
  BD_CLIENTE ||--o{ INTERACCION : ID_CLTE
  BD_CLIENTE ||--o{ RESUMEN_FIN : ID_CLTE
  BD_CLIENTE ||--o{ SISTEMA_BANCO : ID_CLTE
  VISITA ||--|| VISITA_HIST : "ID_VISITA 1:1"

  PARETO {
    string ID_CLTE PK
    date PERIODO PK
    string TIPO_PARETO PK
  }
  INTERACCION {
    string ID_CLTE PK
    date PERIODO PK
    string TIPO_OPER PK
    string TIPO_TRANSAC PK
  }
  RESUMEN_FIN {
    string ID_CLTE PK
    date PERIODO PK
    string TIPO_RES_FNCRO PK
  }
  SISTEMA_BANCO {
    string ID_CLTE PK
    date PERIODO PK
    int COD_BCO PK
    string TIPO_OPER PK
    string TIPO_TRANS PK
  }
  VISITA_HIST {
    int ID_VISITA PK_FK
    string COD_GRUPO FK
  }
```

---

## Reglas de negocio (lectura rápida)

```text
MEGA 1 ──o{ GRUPO (grupo puede no tener mega)
GRUPO 1 ──o{ CLIENTE (cliente puede no tener grupo)
OFICIAL 1 ──o{ PERFIL = cartera canónica
FORM = gestión; PATCH exige terna en DIM_STATUS_ACCION_COMERCIAL
esp pertenece a un solo status (UNIQUE status+esp + FK compuesta en terna)
VISITA es por COD_GRUPO (no por ID_CLTE)
CORREO en FORM = email del actor (no el nombre display)
```

### Canon status / esp

| idStatus | Label | idStatusEsp | Label esp |
|----------|-------|-------------|-----------|
| 1 | Por Contactar | 1 | Contactado |
| 2 | En Proceso | 2 | Cita agendada |
| 2 | En Proceso | 3 | Propuesta enviada |
| 3 | Negocio Logrado | 4 | Negocio logrado |

Defaults al cambiar status: `1→esp1`, `2→esp2` (también vale esp3), `3→esp4`.

---

## Scripts ALTER (BD ya levantada)

| Script | Qué hace |
|--------|----------|
| `tool/api/alter-grupo-mega-fk.sql` | Grupo → mega |
| `tool/api/alter-status-accion-pk.sql` | PK + FK terna |
| `tool/api/alter-cliente-mega-derived.sql` | Quita mega de cliente |
| `tool/api/alter-oficial-fk.sql` | Carnet en perfil/form/bitácora |
| `tool/api/drop-dim-hh.sql` | DROP DIM_HH |
| `tool/api/alter-satelites-pk.sql` | PKs satélites + drop NOM en cliente |
| `tool/api/alter-drop-status-4.sql` | Quita status 4 |
| `tool/api/alter-form-correo.sql` | FORM/bitácora NOM→CORREO |
| `tool/api/alter-perfil-financieras.sql` | DROP NOM perfil + PKs $ + FK hist grupo |
| `tool/api/seed-pipeline-dims-canon.sql` | Canon dims 3 status |

---

## Nombres SQL reales (alias del diagrama)

| Diagrama | Tabla SQL |
|----------|-----------|
| `DIM_MEGA` | `INT_NEG_DIM_MEGA_GRUPO_ECONOMICO` |
| `DIM_GRUPO` | `INT_NEG_DIM_GRUPO_ECONOMICO` |
| `DIM_OFICIAL` | `INT_NEG_DIM_OFICIAL` |
| `DIM_STATUS` | `INT_NEG_DIM_STATUS` |
| `STATUS_ESP` | `INT_NEG_DIM_STATUS_ESPECIFICO` |
| `DIM_ACCION` | `INT_NEG_DIM_ACCION_COMERC` |
| `TERNA` | `INT_NEG_DIM_STATUS_ACCION_COMERCIAL` |
| `DIM_TIPO_CONTACTO` | `INT_NEG_DIM_TIPO_CONTACTO` |
| `BD_CLIENTE` | `INT_NEG_BD_CLIENTE` |
| `PERFIL` | `INT_NEG_PERFIL_CLTE_MERCANTIL` |
| `FORM` | `INT_NEG_FORM_ACCION_COMERCIAL` |
| `BITACORA` | `INT_NEG_FORM_ACCION_COMERC_BITACORA` |
| `VISITA` | `INT_NEG_GESTION_MENSUAL_VISITA` |
| `VISITA_HIST` | `INT_NEG_GESTION_MENSUAL_VISITA_HIST` |
| `CLTE_PRODUC` | `INT_NEG_CLTE_PRODUC` |
| `CONTACTO` | `INT_NEG_CONTACTO_CLTE` |
| `POSICION` | `INT_NEG_POSICION_DIARIA` |
| `PARETO` | `INT_NEG_PARETO_CLTE` |
| `INTERACCION` | `INT_NEG_INTERACCION_FINANCIERA_CLTE` |
| `RESUMEN_FIN` | `INT_NEG_RESUMEN_FINANCIERO_CLTE` |
| `SISTEMA_BANCO` | `INT_NEG_SISTEMA_FINANCIERO_BANCO` |
