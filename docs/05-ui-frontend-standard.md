# Estándar UI frontend (CRM Flutter)

Documento vivo: decisiones de un frontend senior para este monorepo.  
Última actualización: 2026-12-01.

## Skills / guías usadas

| Fuente | Qué aportó |
|--------|------------|
| `.cursor/skills/figma-to-flutter` | Contrato Figma→tokens→ui→page |
| `ui-ux-pro-max` | Prioridad a11y → touch → layout → motion → forms |
| `using-ui-stack` | Grid 8px, 5 estados interacción, motion 150–300ms |
| `accessibility-auditing` | Labels, focus, landmarks |
| `responsive-testing` | Viewports 375 / 768 / 1280 / 1920 |
| Flutter docs *adaptive* | `LayoutBuilder` / `sizeOf`, **no** device-type |
| Material 3 layout | Breakpoints ~600 / 840 / 1200; panes show/hide |

## Librerías UI (decisión)

| Opción | Decisión |
|--------|----------|
| **Material 3** (`useMaterial3: true`) | **Estándar del proyecto** — ThemeData + tokens |
| Syncfusion / PlutoGrid | No: peso + licencia; tablas CRM caben en layout custom |
| `flutter_animate` | No por ahora: `AnimatedSwitcher` / `AnimationController` bastan |
| `go_router` | Pendiente si hay deep-links; hoy shell con estado local |
| Google Fonts runtime | Evitado (CI/offline); tipografía sistema/Roboto |

## Breakpoints (`AppBreakpoints`)

| Nombre | Ancho | Layout |
|--------|------:|--------|
| `compact` | &lt; 600 | Drawer nav; contenido full; tablas → scroll H o cards |
| `medium` | 600–1199 | Sidebar colapsada / rail; content fluid |
| `expanded` | ≥ 1200 | Sidebar 220px + content; max content ~1600 |

Medir con `MediaQuery.sizeOf(context).width` o `LayoutBuilder` — nunca `Platform.isAndroid` para layout.

## Campos de formulario (estándar único)

Widgets canónicos en `packages/ui` — **misma tipografía y padding**:

| Pieza | Token / estilo |
|-------|----------------|
| Label | `textTheme.bodySmall` |
| Valor / hint | `textTheme.bodyMedium` (hint → `textMuted`) |
| Padding interno | `AppSpacing.md` horizontal y vertical |
| Radio | `AppRadii.borderSm` |

- `AppTextField` / `AppSelectField` / `AppSearchField` — no inventar campos sueltos
- Labels siempre visibles (a11y); no solo placeholder
- Overlays (filtros, gestión, reserva, detalle) solo con estos campos

## Status en UI

| Contexto | Widget | Regla |
|----------|--------|-------|
| Tabla / lista lectura | `StatusChip` | **Badge** de solo lectura — sin chevron, no parece select |
| Formularios / editar masivo | `AppSelectField<OpportunityStatus>` | Único lugar para cambiar status |

## Detalle cliente (tabs)

1. **Información** — contacto + clasificación (secciones visuales)  
2. **Posición** — **cuentas bancarias** (ahorro, corriente, MN, ME…)  
3. **Productos** — acciones comerciales del cliente (**solo lectura**; editar en lápiz)  

## Editar gestión (lápiz)

- **Esta gestión** — status / nombre / monto / comentarios de la fila  
- **Gestión masiva** — lista compacta (acción | select inline) + “Estatus para todas” + Aplicar  

Usar `AppInlineSelect` en listas densas; `AppSelectField` en formularios con label.

Vocabulario: `product` en tabla = acción comercial; `bankProducts` = cuentas en Posición.

## Botones y loading

| Widget | Uso |
|--------|-----|
| `AppPrimaryButton` | CTA primario (+ `loading`; `icon` opcional) |
| `AppSecondaryButton` | Cancelar / secundaria (`icon` opcional) |
| `AppTextButton` | Terciario quieto (Borrar, Aplicar, paginación) |
| `AppCloseButton` | X de overlays / drawers / modales |
| `AppIconAction` | Iconos densos de tabla (siempre con tooltip) |
| `AppFilterButton` | Icono filtro junto a búsqueda |
| `AppFilterSelect` | Alias de `AppSelectField` (hint Todos) |
| `AppFilterBar` | Contenedor mínimo (`toolbar` / `form`) |
| `FiltersPanel` | Modal “Criterios…” minimalista |
| `AppSectionTabs` | Tabs subrayados (detalle, editar gestión) |
| `CrmLoading` | Spinner de página / vacío |
| `CrmBusyOverlay` | Scrim + spinner sobre contenido |
| `CrmEmptyState` / `CrmErrorState` | Vacío y error (+ `Reintentar`) |
| `AppOverlayFocus` | Focus trap en modales / drawers |

No inventar `FilledButton`/`OutlinedButton`/`TextButton`/`IconButton` ad-hoc en pantallas CRM; reutilizar estos. Regla: `.cursor/rules/crm-ui-buttons.mdc`.

### Footer de overlays (patrón)

Modales / paneles de acción: **Cancelar** (`AppSecondaryButton`) + CTA (`AppPrimaryButton`).  
Drawers de solo lectura: **Cerrar** (`AppSecondaryButton`) + `AppCloseButton` en el header.

## Motion

| Uso | Duración | Curva |
|-----|----------|-------|
| Cambio de página (shell body) | 220ms | `easeOutCubic` |
| Overlay in/out | 200ms | `easeOut` |
| Hover/press | 150ms | `easeOut` |

Respetar `MediaQuery.disableAnimations` / `preferReducedMotion` → saltar a estado final.

## Layout de página

Todas las pantallas del shell usan `CrmPageFrame` (`packages/ui`):

- Padding responsive (`lg` compact / `xxl` expanded)
- `header` + `Expanded(child)` + `footer` opcional
- Empty: `CrmEmptyState` · Error de carga: `CrmErrorState(onRetry: …)`
- Overlays: envolver con `AppOverlayFocus` + Escape para cerrar

## Interacción premium

- Filas de tabla / KPI: hover con `AppMotion.fast` + fondo suave
- CTA primario: gradient + scale press + shadow
- Debug de estados UI solo con `kDebugMode` (nunca en release)

## Robustez checklist (PR)

- [ ] Sin `Color(0x…)` fuera de `design_tokens`
- [ ] Sin overflow en 1280 y 1920; scroll H controlado en tablas &lt; 1100
- [ ] Targets ≥ 40–48 logical px en acciones
- [ ] `Semantics` / `tooltip` en icon-only
- [ ] Páginas vía `CrmPageFrame`
- [ ] `flutter analyze` + tests widget

## Mapa de pantallas

Ver `docs/inventario/pantallas-copy.md`.
