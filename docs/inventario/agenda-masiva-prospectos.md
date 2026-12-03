# Agenda masiva de prospectos

Referencia visual: `docs/inventario/refs/agenda-masiva-prospectos.jpg`  
Producto en captura: **Control de Gestión de Oportunidades** (Mercantil) — pantalla distinta a la Agenda semanal del Copy Figma CRM.

## Idea de producto

Agendar **varias visitas a la vez** desde un pool de clientes/prospectos: seleccionar en lote → elegir día → asignar hora/notas por cliente → guardar.

No es la vista “semana + día” individual; es un **workspace de planificación masiva**.

## Layout (4 zonas)

```
[ Header + nav ]
[ Filtros globales ]
[ Lista clientes (izq) | Selección + calendario + día (der) ]
[ Footer KPIs + Exportar + Guardar Agenda ]
```

### 1. Header / nav (referencia de otra app)

- Título app + logo Mercantil  
- Nav: Inicio | **Oportunidades Individuales** (activa) | Calendario  
- Usuario: “Ejecutivo Andino”

En nuestro CRM: **misma pantalla Agenda**, toggle `Calendario` | `Agendar masivo` (`AgendaViewMode`).  
Misma store de `AgendaEvent`: al guardar masivo, las visitas aparecen en la semana.

### 2. Filtros globales

| Campo | Ejemplo |
|-------|---------|
| Grupo económico | Grupo Economico Andino |
| Empresa | Inversiones Andinas, C.A. |
| Producto / Solución | Todos |
| Estatus | Todos |
| Acción | Limpiar Filtros |

### 3. Izquierda — “Mis Clientes para Agendar”

Fuente de prospectos a planificar.

- Contador total (ej. 40)  
- Buscador: nombre, RIF o contacto  
- Tabs: **Todos (40)** | **Sin Agendar (28)** | **Agendados (12)**  
- Tabla multi-select:

| Columna | Contenido |
|---------|-----------|
| ☐ | Checkbox (selección múltiple) |
| Cliente | Razón social |
| RIF | Identificación |
| Última Gestión | Fecha |
| Estatus | Badge `Sin Agendar` (azul) / `Agendado` (verde) |

Flujo: marcar filas → aparecen en “Clientes Seleccionados”.

### 4. Derecha — workspace de agendado

**A. Clientes Seleccionados (N)**  
- Chips/tags con nombre + ✕ para quitar  
- “Limpiar Selección”

**B. Agendar Visitas** (split)

| Izq | Der |
|-----|-----|
| Calendario **mensual** (ej. octubre 2026) | Detalle del **día seleccionado** |
| Día activo resaltado | Título largo: “Lunes, 5 de octubre de 2026” |
| Puntos bajo fechas = hay visitas | Una tarjeta por cliente seleccionado |

Cada tarjeta del día:

- Selector de **hora** (09:00 AM, 11:00 AM, 03:00 PM…)  
- Campo **notas** (“Agregar notas (opcional)…”)  
- Menú ⋮ (acciones por ítem)

### 5. Footer sticky

KPIs:

- Clientes asignados  
- Visitas agendadas  
- Pendientes por agendar (+ progreso circular)

CTAs:

- **Exportar Selección** (secundario / Excel)  
- **Guardar Agenda** (primario)

## Flujo de interacción

1. Filtrar pool (grupo / empresa / producto / estatus).  
2. Tab “Sin Agendar” para enfocarse en pendientes.  
3. Multi-select clientes.  
4. Elegir fecha en calendario mensual.  
5. Ajustar hora + notas por cada seleccionado.  
6. Guardar Agenda → pasan a “Agendados”; KPIs se actualizan.

## Vocabulario vs nuestro CRM

| En esta pantalla | En nuestro monorepo |
|------------------|---------------------|
| Cliente / Empresa / RIF | `Opportunity.clientName` + `clientId` (o entidad empresa si se modela) |
| Sin Agendar / Agendado | Estado de visita (distinto de `OpportunityStatus` pipeline) |
| Agendar Visitas | `AgendaEvent` (o visitas ligadas a prospectos) |
| Calendario mensual | Nuevo widget (hoy solo semana) |

## Implicaciones de implementación (cuando se pida)

1. Modo/pantalla **Agenda masiva** reutilizando tokens + `App*` buttons.  
2. Lista seleccionable + chips de selección.  
3. Calendario **mensual** con markers.  
4. Lista del día editable (hora/notas) sincronizada con selección.  
5. Persistencia mock: marcar prospectos como agendados y reflejar en Agenda semanal.  
6. No mezclar con editar gestión de Negocios activos.

## No confundir con

- Agenda Copy Figma (`1:12660` / `1:12835`): semana + reserva individual.  
- Esta captura: **lote + mes + guardar agenda**.
