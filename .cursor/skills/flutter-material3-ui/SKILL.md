---
name: flutter-material3-ui
description: >-
  Build and harden Flutter Material 3 UI in this monorepo (tokens, forms,
  motion, overlays). Use when creating screens, fields, dialogs, tables,
  animations, or polishing CRM UI for web/Windows.
---

# Flutter Material 3 UI (este repo)

## Stack obligatorio

- `ThemeData(useMaterial3: true)` vía `packages/design_tokens` (`AppTheme.light`)
- Colores/spacing/radii solo desde `AppColors` / `AppSpacing` / `AppRadii` / `AppTokens`
- Widgets reutilizables en `packages/ui` antes de inventar en `apps/crm_app`
- Estándar: `docs/05-ui-frontend-standard.md`

## No hacer

- `Color(0x…)` en `apps/` o `packages/ui`
- `google_fonts` en runtime (CI/offline)
- Librerías grid pesadas (Syncfusion, etc.) sin decisión explícita
- Layout por `Platform.is*` o `OrientationBuilder` en la raíz

## Campos

Usar siempre:

| Widget | Uso |
|--------|-----|
| `AppTextField` | Texto / notas / email |
| `AppSelectField` | Dropdown Figma-style |
| `AppSearchField` | Buscador toolbar |
| `AppPrimaryButton` | CTA primario |

Labels visibles (no solo hint). ErrorText cuando haya validación.

## Motion

- Página: `PageFadeBody` (~220ms)
- Overlay/drawer: `OverlayMotion` (~200ms)
- Respetar `AppMotion.reduce(context)`
- Esc cierra modales (`CallbackShortcuts` + Escape)

## Overlays

Filtros / Añadir prospecto / Reserva / Detalle:

1. Scrim semitransparente
2. Focus + Escape
3. Campos canónicos
4. Botones con `minimumSize` ≥ 40

## Tablas

- Desktop: `OpportunityTable` / `FunnelTable`
- Ancho estrecho: `ScrollableTableHost`
- Filas tipadas (`Opportunity`), no strings sueltos como layout

## Checklist

- [ ] Tokens only
- [ ] `LayoutBuilder` / `AppBreakpoints` si el layout cambia
- [ ] Semantics / tooltip en icon-only
- [ ] `flutter analyze` limpio en package tocado
