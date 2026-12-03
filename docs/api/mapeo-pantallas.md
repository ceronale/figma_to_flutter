# Mapeo pantalla → API (en uso)

Actor seed: `OF-10421` / `ana.torres@example.com`. Siempre API (sin mock).

| Pantalla | Endpoint | Estado |
|----------|----------|--------|
| Negocios activos | `GET …/gestiones` (todas; filtro UI 1–2) | Cableado |
| Negocios logrados | mismo + filtro `status.isWon` (idStatus 3) | Cableado |
| Añadir prospecto | dims + `POST …/registro-cliente-accion-comercial` | Cableado |
| Editar gestión | `PATCH /formularios-accion-comercial/{idReg}` | Cableado |
| Edición masiva | mismo PATCH por fila | Cableado |
| Drawer detalle | satélites posiciones/productos/contactos | Cableado |
| Resumen KPIs + embudo | `GET …/totales-accion-vs-status` **sin periodo** | Cableado |
| Agenda lista/crear/editar/mover | `GET/POST/PATCH /visitas-mensuales` | Cableado |

## Por qué no `seguimiento-clientes` en Negocios

La API filtra `TIPO_CARGA = MANUAL` (RN-051). Las gestiones `MASIVA` no salen → descuadre vs Resumen.  
**Negocios usa `…/gestiones`** (sin ese filtro).

## Status UI ↔ API (`GET /dim-status`)

| idStatus | descripStatus | Pantalla |
|----------|---------------|----------|
| 1 | Por Contactar | Activos |
| 2 | En Proceso | Activos |
| 3 | Negocio Logrado | Logrados |
| 4 | Completado | **Fuera de producto** (legado; UI no lo ofrece) |

`idStatusEsp` es satélite de la terna PATCH.

## Embudo Resumen

| Columna UI | Campo API |
|-----------|-----------|
| Por Contactar | `porContactar` |
| En Proceso | `enProceso` |
| Negocio logrado | `negocioLogrado` |

KPI Gestiones = suma de esas tres (excluye `completado`). Sin filtro de mes.

## Nota RN-055 (PATCH formularios)

`NOM_OFICIAL` en formularios = correo del actor (`ana.torres@example.com`).
