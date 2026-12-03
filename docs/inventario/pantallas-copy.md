# Inventario: `aplicacion-sistematica (Copy)`

File: `k60mIWTbpJTAzDhx23qwH2`  
URL: https://www.figma.com/design/k60mIWTbpJTAzDhx23qwH2/aplicacion-sistematica--Copy-?node-id=0-1  
Convención objetivo: `Pantalla - Acción`

## 3 pantallas reales (+ pasos)

| Pantalla | node default | PNG / nota | Pasos (frames) |
|----------|--------------|------------|----------------|
| **Resumen (Inicio)** | `1:7152` | dashboard KPIs | default |
| **Negocios activos** | `1:709` | **piloto Flutter ya casi listo** | ver tabla abajo |
| **Agenda** | `1:12660` | citas + semana | `Agendar citas` `1:12835` |

### Negocios activos — pasos

| Frame name | node | Estado Flutter sugerido |
|------------|------|-------------------------|
| `Negocios activos` | `1:709` | `listDefault` |
| `Negocios activos - Filtros` | `1:1057` | `filtersExpanded` |
| `Negocios activos - Detalle del cliente` | `1:7763` | `detailDrawer` |
| `Negocios activos - Modificar Cliente` | `1:8153` | `editClient` |
| `… Negocios activos - Añadir prospecto` | `1:11825` | `addProspectModal` *(nombre Figma mezclado con Resumen)* |

### Detalle (tabs / subpasos del drawer)

| Frame name | node | Nota |
|------------|------|------|
| `Detalle del Cliente — Posicion Actual del Cliente` | `1:10247` | tab Posición |
| `… Posicion Actual del Cliente Vacio` | `1:10650` | empty state |
| `Detalle del Cliente — Productos del Cliente` | `1:11422` | tab Productos |

### Agenda — pasos

| Frame name | node | Estado |
|------------|------|--------|
| `Agenda del CRM · Citas agendadas` | `1:12660` | `agendaDefault` |
| `Agenda del CRM · Agendar citas` | `1:12835` | `agendaReserve` |

## Flutter (implementado)

- `CrmShell` + sidebar → Resumen / Negocios activos / Negocios logrados / Agenda
- `NegociosActivosPage` pasos: listDefault, filtersExpanded (modal), addProspectModal, detailDrawer, editClient, tabs posición/productos/empty
- `ResumenPage` KPIs + embudo (`1:7152`)
- `AgendaPage` citas del día + semana + panel Reserva (`1:12660` / `1:12835`)
- Debug chips de paso en Negocios activos (debug)
- No 11 routes: 3–4 features + enums

## Naming pendiente en Figma (opcional)

- Unificar a `Pantalla - Acción` puro (hoy Agenda y Detalle aún usan `·` / `—`).
- Renombrar `1:11825` → `Negocios activos - Añadir prospecto`.
