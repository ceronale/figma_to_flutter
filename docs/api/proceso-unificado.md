# Proceso unificado GesCom → API → Flutter

> Análisis de esquema `GesCom` (`modelo.clean.sql` + seeds) cruzado con pantallas cableadas.  
> Actor operativo: `OF-10421` / `ana.torres@example.com`.  
> Nota: al generar este doc, SQL `:5490` y API `:8091` estaban **DOWN** (Docker apagado); el modelo sale del extract + seeds del repo.

---

## 1. Una sola historia de negocio

```
Oficial (DIM_OFICIAL)
   │  cartera = clientes con PERFIL.CARNET_OFICIAL = su carnet
   ▼
Cliente (BD_CLIENTE) ──┬── PERFIL_CLTE (cartera canónica)
                       ├── CONTACTO / PRODUC / POSICION / … (satélites)
                       └── FORM_ACCION_COMERCIAL  ← corazón del CRM
                                │  ID_REG (secuencia)
                                │  ID_ACCION + ID_STATUS + ID_STATUS_ESP (terna)
                                │  NOM_OFICIAL = correo (RN-055)
                                ▼
                         BITACORA (historial, solo lectura API)
                       
Agenda en paralelo:
  GESTION_MENSUAL_VISITA (por COD_GRUPO, no por ID_CLTE)
```

Todo lo que la oficial “gestiona” es una **fila de formulario** (acción comercial sobre un cliente). Resumen / Activos / Logrados / Editar / Alta prospecto leen o escriben esa misma tabla (vía vistas/API). Agenda es otro eje (visitas por grupo).

---

## 2. Tablas por capa

### Dimensiones (catálogo)

| Tabla | PK | Rol |
|-------|----|-----|
| `INT_NEG_DIM_OFICIAL` | `CARNET_OFICIAL` | Oficial + correo |
| `INT_NEG_DIM_STATUS` | `ID_STATUS` | 1 Por Contactar … 4 Completado |
| `INT_NEG_DIM_STATUS_ESPECIFICO` | `ID_STATUS_ESP` | Sub-motivo; FK a status |
| `INT_NEG_DIM_ACCION_COMERC` | `ID_ACCION_COMERC` | Producto/acción |
| `INT_NEG_DIM_STATUS_ACCION_COMERCIAL` | (acción, status, esp) | **Terna válida** PATCH (RN-021/022) |
| `INT_NEG_DIM_TIPO_CONTACTO` | `ID_TIPO_CONTACTO` | Canal de contacto |
| `INT_NEG_DIM_GRUPO_ECONOMICO` | `COD_GRUPO` | Grupo |
| `INT_NEG_DIM_MEGA_GRUPO_ECONOMICO` | `COD_MEGA_GRUPO` | Mega |
| `INT_NEG_DIM_HH` | `ID_HH` | Horarios agenda |

### Maestros / hechos

| Tabla | PK | Rol |
|-------|----|-----|
| `INT_NEG_BD_CLIENTE` | `ID_CLTE` | Cliente |
| `INT_NEG_PERFIL_CLTE_MERCANTIL` | `ID_CLTE` (+ carnet) | **Quién es dueño** de la cartera |
| `INT_NEG_FORM_ACCION_COMERCIAL` | `ID_REG` | Gestión / oportunidad |
| `INT_NEG_FORM_ACCION_COMERC_BITACORA` | `ID_REG` | Histórico |
| `INT_NEG_GESTION_MENSUAL_VISITA` | `ID_VISITA` | Cita agenda |
| `INT_NEG_GESTION_MENSUAL_VISITA_HIST` | `ID_VISITA` | Hist visitas |
| Satélites cliente | por `ID_CLTE` | productos, contactos, posición, etc. |

---

## 3. Procesos = un flujo con 5 puertas Flutter

```mermaid
flowchart TB
  subgraph dims [Dims]
    S[DIM_STATUS 1-4]
    E[DIM_STATUS_ESP]
    A[DIM_ACCION]
    T[DIM_STATUS_ACCION terna]
    O[DIM_OFICIAL]
  end

  subgraph core [Hecho]
    P[PERFIL cartera]
    C[BD_CLIENTE]
    F[FORM_ACCION_COMERCIAL]
    V[VISITA_MENSUAL]
  end

  O --> P
  P --> C
  C --> F
  A --> F
  S --> F
  E --> F
  T -.->|valida PATCH| F
  C -->|COD_GRUPO| V

  subgraph ui [Flutter]
    R[Resumen]
    NA[Activos]
    NL[Logrados]
    ED[Editar PATCH]
    AP[Alta prospecto]
    AG[Agenda]
  end

  F -->|gestiones / totales-accion-vs-status| R
  F -->|gestiones status 1-2| NA
  F -->|gestiones status 3| NL
  ED -->|PATCH formulario| F
  AP -->|POST registro| F
  AG -->|GET/POST visitas| V
```

| Proceso UI | Lee | Escribe | Regla clave |
|------------|-----|---------|-------------|
| **Resumen** | `…/totales-accion-vs-status` (agrega FORM) | — | Misma fuente KPIs + tabla |
| **Activos** | `…/gestiones` → filtra status 1–2 | — | No usar `seguimiento` (RN-051 MANUAL-only) |
| **Logrados** | mismas gestiones → status 3 | — | |
| **Editar** | — | `PATCH /formularios…/{idReg}` | `idStatus`+`idStatusEsp` en terna; `NOM_OFICIAL`=correo |
| **Alta prospecto** | dims | `POST …/registro-cliente-accion-comercial` | Crea/usa cliente + FORM |
| **Drawer** | satélites por `idClte` | — | Evitar GET cliente con guiones (RN-068) |
| **Agenda** | `visitas-mensuales` | POST (+ PATCH drag pendiente) | Clave = `codGrupo`, no cliente |

---

## 4. Ciclo de vida de una gestión (`ID_REG`)

1. **Alta** — POST registro (o seed) → fila en `FORM_ACCION_COMERCIAL` con status 1 + esp 1 típico.  
2. **Pipeline** — PATCH cambia `ID_STATUS` (1→2→3/4). Esp se reusa si status no cambia; si cambia, terna default (1→1, 2→2, 3→4, 4→5).  
3. **Activos** muestran 1–2; **Logrados** el 3; **Completado (4)** no entra en esas listas.  
4. **Bitácora** guarda versiones (API solo lectura).  
5. **Resumen** cuenta las mismas filas por acción × status (periodo).

`TIPO_CARGA`: `MANUAL` | `MASIVA`. Resumen/gestiones ven ambas; `seguimiento-clientes` solo MANUAL → por eso Flutter no lo usa en tablas.

---

## 5. Aislamiento del oficial

- Cartera: `PERFIL.CARNET_OFICIAL = OF-10421`.  
- Formularios: `NOM_OFICIAL = ana.torres@example.com` (no el nombre display).  
- API mutaciones: `infoMsg.userId` = ese correo (RN-059).

---

## 6. Gaps (proceso incompleto)

| Hueco | Impacto |
|-------|---------|
| Agenda drag sin PATCH | Mueve solo en memoria |
| Visita sin `nomClte` | Label = grupo económico |
| Embudo Figma “Negociación” | No hay 5.º `ID_STATUS` → columna 0 |
| SQL/API local DOWN | Hay que `docker compose up` para QA en vivo |

---

## 7. Cómo volver a validar en vivo

```powershell
# levantar SQL Edge + API (según api/_extract)
# luego:
sqlcmd … -Q "SELECT ID_STATUS, DESCRIP_STATUS FROM GesCom.INT_NEG_DIM_STATUS"
# y smoke Flutter USE_MOCK_DATA=false
```
