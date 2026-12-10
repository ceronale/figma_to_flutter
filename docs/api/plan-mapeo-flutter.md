# Plan: API `sistematica` ↔ Flutter CRM

Objetivo: que cada pantalla/widget del monorepo consuma endpoints reales (o un adapter mock→API) sin romper el kit UI.

Estado actual: **UI + capa data**; mocks por defecto (`USE_MOCK_DATA=true`); Negocios activos cableado a `seguimiento-clientes` con flag.

---

## 1. Matriz pantalla → endpoints

| Pantalla Flutter | screenId | Qué muestra hoy | Endpoint(s) API | Cuadra? |
|------------------|----------|-----------------|-----------------|---------|
| `ResumenPage` | `resumen` | KPIs + `FunnelTable` hardcode | `GET /oficiales/{carnet}/totales` + `…/totales-por-accion` (+ opcional `…/resumen-clientes`) | Parcial — columnas embudo distintas |
| `NegociosActivosPage` | `negociosActivos` | `Opportunity` mock | Preferir `GET …/seguimiento-clientes` o `…/gestiones`; alternativa ligera `…/oportunidades` | Parcial — modelo UI más rico que `OportunidadResponse` |
| `NegociosLogradosPage` | (sidebar) | Filtra `status == logrado` | Mismo listado + filtro `idStatus` / `descripStatus` (dims) | Sí con filtro |
| Drawer `ClientDetailDrawer` | `detalleCliente` | Tabs info / posición / productos | `GET …/cartera` (ficha) **o** satélites: `/cliente-productos`, `/posiciones-diarias`, `/cliente-contactos`, formularios/bitácoras | Sí |
| `EditManagementPanel` | edit | Editar gestión | `PUT/PATCH /formularios-accion-comercial/{idReg}` | Sí |
| `AddProspectModal` | `altaProspecto` | Draft local | `POST …/registro-cliente-accion-comercial` | Sí (mapear campos) |
| `AgendaPage` | `agenda` | `AgendaEvent` mock | `GET/POST/PATCH /visitas-mensuales` (+ `dim-tipos-contacto`) | Parcial — visita = grupo, no cliente; gestiones traen `fchCita`/`hhCita` (texto/datetime; sin dim-hh) |
| Filtros / selects | — | listas hardcode | `dim-acciones-comerciales`, `dim-status`, `dim-tipos-contacto`, `dim-grupos-economicos` | Sí |
| Shell / oficial | — | estático | `dim-oficiales` + sesión (`carnet` + `correo`) | Falta auth/sesión en Flutter |

---

## 2. Mapeo de modelos (campos)

### 2.1 Negocios activos — `Opportunity` ↔ API

| Campo UI (`Opportunity`) | Fuente API recomendada | Notas |
|--------------------------|------------------------|-------|
| `clientId` | `idClte` | |
| `clientName` | `nomClte` | |
| `economicGroup` | `nomGrupo` / `codGrupo` | |
| `product` | `descripAccionComerc` / `accionComerc` | Es **acción comercial**, no cuenta |
| `status` | `idStatus` + `descripStatus` → `OpportunityStatus` | Tabla de mapeo §2.2 |
| `campaignDate` | `fchProc` o `fchCita` | Definir regla de negocio |
| `lastManagementDate` | `fchProc` / bitácora | Puede requerir join bitácora |
| `amountAchieved` | `mtoOport` | String en API |
| `comments` | `coment` | |
| `companyContact` | `nomContacto` | |
| `contactCategory` / `relationshipType` | `tipoContacto` / dims | |
| `bankProducts` | `ClienteProductoResponse` / posición | Cargar en drawer, no en cada fila |
| `expandable` | derivado UI | |

**Decisión:** listado de tabla → `SeguimientoClienteResponse` o `GestionOficialResponse` (no solo `OportunidadResponse`, que no trae monto/cita/comentario).

### 2.2 Estatus UI ↔ `dim-status`

Hoy UI:

| `OpportunityStatus` | Label UI |
|---------------------|----------|
| `prospecto` | Prospecto / En captación |
| `enAnalisis` | En análisis |
| `negociacion` | Negociación |
| `noLogrado` | No logrado |
| `logrado` | Logrado |

API: `idStatus` + `descripStatus` (catálogo vivo).

**Acción:** al integrar, bajar `GET /dim-status` y crear mapa `idStatus → OpportunityStatus` (o dejar de hardcodear el enum y usar descripción + color desde tokens). Hasta tener IDs reales del seed, documentar supuestos en una tabla `docs/api/status-map.md`.

Embudo Resumen API (`porContactar` / `enProceso` / `negocioLogrado`) **no** es el mismo eje que las 5 columnas Figma. Opciones:

1. Remapear pivote API → columnas UI con reglas RN (preferido si RN lo definen).
2. Cambiar `FunnelTable` a columnas API (rompe paridad Figma).
3. Usar `totales-accion-vs-status` y pivotar en cliente.

### 2.3 Alta prospecto — `AddProspectDraft` ↔ registro

| UI | API `RegistroClienteAccionComercialRequest` |
|----|-----------------------------------------------|
| `clientId` (RIF) | `idClte` |
| `clientName` | `nomClte` |
| `product` (string) | `idAccionComerc` (resolver vía dim) |
| `contactType` (string) | `idTipoContacto` (resolver vía dim) |
| `contactName` | `nomContacto` |
| `comments` | `coment` |
| — | `codGrupo`, `mtoOport`, `fchCita`, `hhCita` opcionales |

### 2.4 Agenda — `AgendaEvent` ↔ visitas / gestiones

| UI | API | Gap |
|----|-----|-----|
| `start` / `end` | `fchHhVisita` (visita) o `fchCita`+`hhCita` (gestión) | Visita no trae duración; UI inventa fin |
| `clientName` | no en visita; sí `nomClte` en gestiones | Resolver por `codGrupo` → clientes del grupo o usar gestiones como fuente de “citas” |
| `topic` | tipo contacto / acción | Definir |
| `id` | `idVisita` o `idReg` | |
| Pool masivo `AgendaProspect` | seguimiento / oportunidades filtradas | `Sin Agendar` vs visita con `indicAgenda` |

**Decisión a cerrar con negocio:** ¿la Agenda Figma es `visitas-mensuales` o el calendario de `fchCita` de formularios/gestiones?

### 2.5 Detalle cliente

| Tab UI | API |
|--------|-----|
| Información | `ClienteResponse` + `PerfilCliente` + contactos + acciones |
| Posición | `PosicionDiaria` (`balance`, `saldoBs`, `saldoUsd`, `fchUltActualiz`) |
| Productos | `ClienteProductoResponse` → map a `ClientBankProduct` (nombre/cuenta/moneda; API es más crediticia) |

Atajo: una llamada `GET /oficiales/{carnet}/cartera` trae `ClienteFichaResponse` completa (productos, contactos, visitas, posiciones, etc.).

---

## 3. Arquitectura Flutter (capa data)

Seguir skill `flutter-apply-architecture-best-practices`:

```text
apps/crm_app/lib/
  data/
    models/          # DTOs JSON (ApiResponse, OportunidadDto, …)
    services/        # SistematicaApiClient (Dio/http)
    repositories/    # OpportunityRepository, AgendaRepository, …
  domain/            # (opcional) mappers → Opportunity, AgendaEvent
  features/…         # pages actuales; inyectar repos / ViewModels
```

`packages/ui` se queda **presentation-only** (widgets + modelos de UI). Los DTOs de red no viven en `ui`.

Contrato cliente HTTP:

1. Base URL configurable (`--dart-define=API_BASE=http://127.0.0.1:8091`).
2. Envelope parseado; fallar si `code != 0`.
3. GET sin body; mutaciones con `infoMsg` generado en client.
4. Header `Authorization` (placeholder hasta auth real).
5. Actor: `carnetOficial` + `correo` desde sesión/config.

Feature flag: `useMockData=true` por defecto hasta que la API local esté healthy.

---

## 4. Fases de implementación

### Fase A — Contrato y entorno (docs + run)

- [x] Extraer/analizar tar API y documentar (`sistematica.md`, `openapi.yaml`)
- [ ] Ignorar `api/_extract/` en git
- [ ] Checklist local: Docker API + SQL + `/actuator/health/readiness`
- [ ] Exportar/consultar `dim-status` real → `status-map.md`

### Fase B — Cliente HTTP + envelope

- [ ] Package o carpeta `data/` con `ApiResponse<T>`, `PageMeta`, `InfoMsg`
- [ ] `SistematicaApiClient`: GET list/get, POST envelope
- [ ] Smoke: `dim-status` + `dim-acciones-comerciales`

### Fase C — Negocios activos (piloto datos)

- [ ] Repo: `listOportunidades(carnet)` → mapea a `List<Opportunity>`
- [ ] Sustituir `mock_opportunities` detrás de flag
- [ ] Filtros UI → query (`idClte`, `codGrupo`) + page/limit
- [ ] Modal alta → `POST registro-cliente-accion-comercial`
- [ ] Edit panel → `PATCH formularios-accion-comercial/{idReg}`

### Fase D — Detalle cliente

- [ ] Cargar ficha (cartera filtrada o satélites) al abrir drawer
- [ ] Mapear productos / posición empty state (ya existe UI)

### Fase E — Resumen

- [ ] KPIs desde `…/totales`
- [ ] Embudo: decidir remap §2.2 y cablear `…/totales-por-accion`

### Fase F — Agenda

- [ ] Cerrar decisión visitas vs gestiones
- [ ] CRUD visitas o patch de citas en formularios
- [ ] Agendado masivo: batch de POSTs + estados `indicAgenda`

### Fase G — Hardening

- [ ] Errores → banners/snackbars del kit
- [x] Paginación API: `fetchAllPages` acumula `meta` (gestiones/visitas/clientes); UI 7 filas sigue local (filtros en memoria)
- [ ] Tests de mapper + 1 smoke integration contra mock server / wiremock
- [ ] Quitar mocks cuando `useMockData=false` en CI opcional

---

## 5. Gaps / riesgos (no ignorar)

1. **Nombres de columnas embudo** UI ≠ API → decisión de producto.
2. **Agenda sin `nomClte` en visitas** → diseño de join o fuente alternativa.
3. **Auth** solo `Authorization` + correo actor; Flutter aún no tiene login.
4. **`ClientBankProduct`** vs modelo crediticio API (`mtoLimCdto*`, mora…) — la UI de cuentas puede ser simplificación Figma.
5. **IDs de secuencia / `idVisita` obligatorio en create** — el front debe obtener/generar según RN.
6. Secretos: no commitir `.env` del extract; solo tars + docs.

---

## 6. Orden recomendado de PRs

1. Docs API + gitignore extract (este entregable).
2. `data/` client + dims smoke (sin UI).
3. Negocios activos live (flag mock).
4. Alta prospecto + edit gestión.
5. Drawer ficha.
6. Resumen KPIs/embudo.
7. Agenda (tras decisión de dominio).

---

## 7. Criterio de “cuadrado”

Una pantalla cuadra cuando:

- [ ] Endpoint(s) y DTO identificados en esta matriz
- [ ] Mapper UI ↔ DTO escrito y testeado
- [ ] Loading / empty / error usan widgets del kit
- [ ] Paridad visual Figma no se rompe (mismos tokens/widgets)
- [ ] Mock o API intercambiables por flag
