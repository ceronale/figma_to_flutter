# QA — inconsistencias encontradas (Flutter ↔ API)

## Corregidas en app / datos locales

| Problema | Causa | Fix |
|----------|-------|-----|
| Resumen KPI ≠ tabla | Fuentes distintas / unidades mezcladas | Misma fuente `totales-accion-vs-status` |
| Activos/logrados incompletos | `seguimiento-clientes` solo `MANUAL` | Usar `…/gestiones` |
| Logrados 2 vs 4 en resumen | Idem filtro MANUAL | Idem |
| Grupo/sector vacíos en tablas | `gestiones` no trae grupo | Join app con `GET /clientes` + dims |
| Editar status → 422 | Ternás DIM incompletas | Seed SQL ternas + enviar `idStatusEsp` |
| Filtro “Negociación” | No existe en dim-status | UI usa 3 estados de producto |
| Completado en UI | Huérfano fuera de tablas | Quitado de selects/embudo |
| Periodo Resumen ≠ gestiones | periodo fijo | Resumen sin `periodo` (toda la data) |
| Columna Negociación=0 | Sin eje API | Columna eliminada del embudo |
| PATCH status “no guarda” | esp omitido / idStatus null reusa esp malo / idReg null OK falso | Mapper + `toJson` + Err sin idReg + tests; ver `auditoria-anti-regresion.md` |
| Agenda muestra `GRP-…` | Visita = grupo, no cliente | Resolver nombre vía dim grupos |

## Pendiente / pedir al equipo API (sin cambiar su código desde aquí)

1. **`GET …/cartera` → 500** — drawer usa satélites; conviene arreglar cartera.
2. **Agenda por cliente** — `visitas-mensuales` es por `codGrupo`, no `nomClte`/`idClte`. Si Figma es por cliente, hace falta contrato nuevo o join documentado.
3. **Deprecar Completado (`idStatus=4`)** + migrar filas FORM.
4. **`seguimiento-clientes` vs gestiones** — documentar RN-051 (solo MANUAL).
5. **`oportunidades`** — INNER JOIN grupo: clientes sin `COD_GRUPO` no salen.
6. **Filtros / paginación de tablas → API** — hoy grupo, producto, estatus, búsqueda y páginas son **Local** (sobre `listAllGestiones`). Cuando crezca el volumen por oficial, mover filtros + `page` al endpoint de gestiones (query params) y dejar de filtrar/paginar solo en front.
7. **Categoría / tipo de relación en Detalle** — vienen de `GET /cliente-contactos` (`categContacto`, `tipoRel`). `registro-cliente-accion-comercial` solo manda `idTipoContacto` + `nomContacto` a la gestión; **no** crea/actualiza el satélite de contactos. Por eso un prospecto nuevo muestra Tipo de contacto (gestión) pero Categoría / Tipo de relación suelen quedar en "—" hasta que existan en contactos.
8. **`PATCH`/`PUT /formularios-accion-comercial/{idReg}` → 403** — con actor válido (`correo=ana.torres@example.com` + `carnetOficial=OF-10421`) el **GET** del mismo `idReg` responde 200, pero PATCH/PUT responden `403 No tienes permiso para acceder a datos de otro oficial`. Bloquea Editar gestión en el CRM. Front ya envía query actor + `infoMsg.userId`; falta fix API de autorización en escritura.

## Conteos esperados (seed Ana, nov-2026)

| Vista | Esperado |
|-------|----------|
| Gestiones totales | 18 |
| Activos (status 1+2) | 12 |
| Logrados (status 3) | 4 |
| No logrado (status 4) | 2 (fuera de activos/logrados) |
| Resumen total clientes | 11 |
| Resumen gestiones | 18 |
| Resumen negocio logrado | 4 |
