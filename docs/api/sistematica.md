# API `sistematica` (backend CRM)

Fuente: `api/sistematica.tar.gz` (Spring Boot 4 + Azure SQL esquema `GesCom`).  
Contrato máquina: [`openapi.yaml`](./openapi.yaml) (también servido en runtime como `/openapi.yaml`).

## Qué es

API de **gestión comercial / sistemática de clientes** (Mercantil). No es la API de Figma: es el backend real del CRM que el Flutter debe consumir.

| Ítem | Valor |
|------|--------|
| Base local | `http://127.0.0.1:8091` |
| Health | `GET /actuator/health/readiness` |
| Swagger | `/swagger-ui.html` |
| OpenAPI | `/openapi.yaml` |
| Zona | `America/Caracas` |
| `app.id` | `sistematica-appl` |
| Auth | cabecera única `Authorization` |
| Estándar respuesta | v2.0.0 |

Artefactos en repo:

- `api/sistematica.tar.gz` — código Java + Docker API
- `api/docker-azure-sql.tar` — compose/init SQL seed (BD local opcional)
- Extraer solo en local: `api/_extract/` (**no versionar**; puede traer `.env`)

## Contrato de mensajes

### Respuesta (todas)

```json
{
  "infoMsg": { "id": "uuid", "timestamp": "...", "canal": "...", "appId": "...", "userId": "..." },
  "code": 0,
  "message": "Consulta realizada con éxito",
  "meta": { "page": 1, "limit": 20, "totalRecords": 100, "totalPages": 5 },
  "data": {}
}
```

- Éxito: HTTP 200 + `code: 0` (también en creates/updates).
- Listados: `meta` presente; ítem único: `meta` omitido/`null`.
- Errores: cuerpo de error con `ErrorItem` (campo + mensaje).

### Request

| Método | Body |
|--------|------|
| GET | **Sin body** (filtros solo query/path). `infoMsg` de respuesta lo genera la API. |
| POST / PUT / PATCH | Envelope `{ "infoMsg": {...}, "data": {...} }` |

`infoMsg` de mutación: `id` UUID, `canal`, `appId` (= `sistematica-appl`), `userId` = correo del oficial (aislamiento RN-059).

### Paginación (query)

| Param | Default | Notas |
|-------|---------|--------|
| `page` | 1 | base 1 |
| `limit` | 20 | 1–100 |
| `sort` | — | `campo,asc` \| `campo,desc` |

**Uso Flutter (CRM):** la API pagina a ≤100. El cliente acumula con `fetchAllPages` / `listAllGestiones` / `listAllVisitas` / `listAllClientes` (recorre `page` mientras `meta.hasNext`). La UI de tabla (7 filas) sigue siendo paginación **local** sobre esa lista, para que buscar/filtrar no queden a medias.

### Reglas clave

- **C/R/U sin DELETE** (DELETE → 405).
- Actor operativo: correo / `carnetOficial`; cartera canónica vía `PERFIL.CARNET_OFICIAL`.
- `idReg` de formularios: secuencia `GesCom.SEQ_FORM_ACCION_COMERCIAL_ID_REG`.
- CORS local: orígenes `localhost` / `127.0.0.1` (sin `*` global).

## Catálogo de endpoints

### Dimensiones (catálogos — solo GET)

| Path | Uso Flutter típico |
|------|--------------------|
| `GET /dim-acciones-comerciales` | Opciones “producto / acción” (alta prospecto, filtros) |
| `GET /dim-acciones-comerciales/{id}` | Detalle |
| `GET /dim-status` | Chips de estatus (`OpportunityStatus`) |
| `GET /dim-status/{id}` | Detalle |
| `GET /dim-status-especificos` | Sub-estatus |
| `GET /dim-status-accion-comercial` | Combinaciones válidas acción × status |
| `GET /dim-tipos-contacto` | Tipo contacto (modal / agenda) |
| `GET /dim-grupos-economicos` | Grupo económico |
| `GET /dim-mega-grupos-economicos` | Mega grupo |
| `GET /dim-oficiales` | Oficiales |
| `GET /dim-hh` | Horarios (agenda) |

### Maestros mutables (C/R/U)

| Path | Métodos | Uso |
|------|---------|-----|
| `/clientes` | GET list, POST; `/{idClte}` GET/PUT/PATCH | Alta / ficha cliente |
| `/perfiles-cliente` | GET list, POST; `/{idClte}` GET/PUT/PATCH | Perfil / cartera oficial |
| `/formularios-accion-comercial` | GET list, POST; `/{idReg}` GET/PUT/PATCH | Gestión / editar acción |
| `/visitas-mensuales` | GET list, POST; `/{idVisita}` GET/PUT/PATCH | Agenda (citas) |
| `/bitacoras-accion-comercial` | GET list; `/{idReg}` GET | Historial (solo lectura) |
| `/visitas-mensuales-hist` | GET list; `/{idVisita}` GET | Histórico visitas |

### Lecturas satélite (cliente)

| Path | Uso en drawer detalle |
|------|------------------------|
| `GET /cliente-productos` | Tab productos |
| `GET /cliente-contactos` | Contactos |
| `GET /cliente-pareto` | Pareto |
| `GET /posiciones-diarias` | Tab posición |
| `GET /resumenes-financieros` | Resumen financiero |
| `GET /interacciones-financieras` | Interacciones |
| `GET /sistema-financiero-banco` | Sistema financiero |

### Consultas por oficial (APIs 1–7)

Base: `/oficiales/{carnetOficial}/…`  
Query común frecuente: `correo`, a veces `idClte`, `codGrupo`, + paginación.

| # | Path | DTO principal | Pantalla Flutter |
|---|------|---------------|------------------|
| 1 | `GET …/cartera` | `CarteraOficialResponse` → fichas `ClienteFichaResponse` | Detalle cliente / preload |
| 1b | `GET …/gestiones` | `GestionOficialResponse` | Filas ricas de gestión |
| 2 | `GET …/totales` | `TotalesOficialResponse` | KPIs Resumen |
| 3 | `GET …/totales-accion-vs-status` | pivote acción×status | Embudo / pivotes |
| 4 | `GET …/totales-por-accion` | `PivoteOficialAccionResponse` | Tabla embudo Resumen |
| 5 | `GET …/resumen-clientes` | `ResumenClienteFilaResponse` | Resumen por tipo oportunidad |
| 6 | `GET …/seguimiento-clientes` | `SeguimientoClienteResponse` | Negocios activos (fila completa) |
| 7 | `GET …/oportunidades` | `OportunidadResponse` | Lista oportunidades (ligera) |
| — | `POST …/registro-cliente-accion-comercial` | request+result | Modal **Añadir prospecto** |

## DTOs que más importan al front

### `OportunidadResponse` (lista liviana)

```
idClte, nomClte, codGrupo, nomGrupo, nomOficial,
idAccionComerc, descripAccionComerc, idStatus, descripStatus
```

### `SeguimientoClienteResponse` / `GestionOficialResponse` (fila rica)

Además de cliente/acción/status: `mtoOport`, `fchCita`, `hhCita`, `coment`, `nomContacto`, `idTipoContacto`, `fchProc`, `tipoCarga`, status específico, etc.

### `VisitaMensualResponse` (agenda)

```
idVisita, codGrupo, indicAgenda, idTipoContacto, fchHhVisita, indicVisita, fchActActualiz
```

Nota: la cita en API cuelga de **grupo económico** (`codGrupo`) + datetime; no trae `nomClte` directo. Nombre de cliente/contacto puede venir de gestiones (`fchCita`/`hhCita`) o de la ficha/cartera.

### `PivoteOficialAccionResponse` (embudo)

Columnas API: `porContactar*`, `enProceso*`, `negocioLogrado*`, totales.  
UI Flutter actual usa: Prospecto / En análisis / Negociación / No logrado / Logrado → **hay que mapear estatus**, no 1:1 de nombres.

### `RegistroClienteAccionComercialRequest` (alta prospecto)

```
idClte*, nomClte, idAccionComerc*, codGrupo, nomContacto, coment, mtoOport, fchCita, hhCita, idTipoContacto
```

## Cómo levantar (referencia)

Ver README dentro del tar. Resumen:

```powershell
# extraer → api/_extract/sistematica
copy .env.example .env   # DB_* reales; IP_SERVIDOR=127.0.0.1; PUERTO=8091
docker compose up -d --build
```

Requiere Azure SQL / SQL Server alcanzable (ej. puerto 5490) con esquema `GesCom` y la secuencia de `idReg`.

## Relación con este monorepo Flutter

Hoy el CRM Flutter usa **mocks** por defecto (`USE_MOCK_DATA=true`). Con `false`, Negocios activos lee `GET /oficiales/{carnet}/seguimiento-clientes` (actor seed `OF-10421`).

Guía: [`flutter-client.md`](./flutter-client.md) · plan: [`plan-mapeo-flutter.md`](./plan-mapeo-flutter.md).
