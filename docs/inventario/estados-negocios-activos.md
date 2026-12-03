# Inventario: “Detalle del Cliente — Todos los clientes”

Fuente: árboles Figma depth=8 (batches 1–4). File `yWSNfBKvJoN0jneNFSx6Nj`.

## Conclusión

**32 frames ≠ 32 pantallas.** Es **1 shell CRM** + **~8–12 estados de UI** (muchos frames son copias casi iguales).

Para Flutter: **una** `NegociosActivosPage` (o `CrmShell` + contenido) con flags/overlays, no 32 routes.

## Shell común (siempre)

```
AppHeader (logo, título Power Apps, settings, help, avatar)
AppSidebar (Resumen | Negocios activos | Negocios logrados | Agenda)
Contenido:
  título "Gestión de oportunidades Mercantil Banco"
  CTA "+ Añadir Prospecto"
  Filtro + Buscador
  [cuerpo según estado]
```

Instances recurrentes a portar como widgets: `Botones genérico`, `Filtro`, `Buscador/Top`, `buscador`, `Estatus`, `Editar`, `Títulos`, paginado (`Anterior`/`siguiente`).

## Estados canónicos (v1 a replicar)

| Estado Flutter | Qué se ve | Frame(s) referencia | Notas |
|----------------|-----------|---------------------|-------|
| `listDefault` | Tabla 11 filas + chips de estatus + editar + ver detalle | `1:709` | Mejor referencia de chips: En análisis, Negociación, Prospecto, No logrado… |
| `listWithPagination` | Igual + paginado | grupo `1:4582`… | 4 copias casi iguales |
| `filtersExpanded` | Más buscadores / Mes / colapsable / Borrar | grupo `1:1057`… (11 frames) | Panel de filtros abierto |
| `rowMenuOpen` | Instance `Opciones` ×3 | `1:10247`, `1:11019`, `1:11422` | Menú contextual por fila |
| `bannerRecommend` | `Banner te recomendamos` + Check | `1:7411` | Banner encima de la lista |
| `alertOnRow` | `Alerta-gradiente-24x24` | `1:10650` | Alerta en fila |
| `addProspectModal` | Muchos `Buscador/Top` + textos “Añadir prospecto” | `1:11825`, `1:12226`, `1:9826` | Modal/form alta |
| `detailOrExtraPanel` | altura 1107 + `Icono +` | `1:8153`…, `1:9402` | Contenido extra / panel |
| `dashboardResumen` | KPIs (Total Clientes, Ventas…) + embudo Prospecto→… | `1:7152`, `1:7281` | **Otra vista** (no la tabla); mismo nombre de frame, mal nombrada |
| `negociosLogradosTable` | Tabla con “Monto logrado”, más `Textos`/`Elemento tabla` | `1:7763` | Variante de tabla / sección logrados |

## Modelo de datos mínimo (tabla)

Fila = oportunidad:

- `campaña` (fecha)
- `cliente` (nombre + cédula)
- `producto`
- `estatus` (enum + color chip)
- `motivoEstatus`
- `contacto` (tel + email)
- acción: ver detalle / editar / opciones

Estatus observados: `En análisis`, `Negociación`, `Prospecto / En captación`, `No logrado`, más motivos (`Agendado por visitar`, `Cliente pre aprobado`, `En espera de documentos…`, `Por asignar`, `Por contactar`).

## Qué NO hacer

- Generar 32 páginas Dart
- Tratar `1:7152` (dashboard) como la misma UI que la tabla
- Hardcodear los 11 clientes de Valeria Gómez como layout fijo — son **datos mock**

## Orden de implementación sugerido

1. `CrmShell` + tokens  
2. `OpportunityTable` + `StatusChip` + row actions (`listDefault` ← `1:709`)  
3. `filtersExpanded`  
4. `addProspectModal`  
5. `dashboardResumen` como pantalla Sidebar “Resumen” si aplica  
6. Resto de overlays (banner, alerta, opciones)
