---
name: flutter-forms-a11y
description: >-
  Implement accessible Flutter forms and overlays (labels, focus, Escape,
  errors, touch targets). Use when building or reviewing text fields, dropdowns,
  dialogs, drawers, or keyboard UX in the CRM app.
---

# Flutter forms + a11y (este repo)

## When

- Nuevos formularios (prospecto, filtros, reserva, detalle)
- Revisión de modales / drawers
- Quejas de “no se puede tabular / Escape no cierra”

## Rules

1. **Label siempre** — `AppTextField.label` / `AppSelectField.label`; no solo `hint`.
2. **Focus** — overlay abre con `Focus(autofocus: true)`.
3. **Escape** — `CallbackShortcuts` + `LogicalKeyboardKey.escape` → `onClose`.
4. **Icon-only** — `tooltip:` + prefer `Semantics(button: true, label: …)`.
5. **Targets** — acciones ≥ 40–48 logical px (`minimumSize` / padding).
6. **Errores** — `errorText` en el campo; no solo `SnackBar`.
7. **Contraste** — tokens `AppColors`; no grises &lt; AA sobre blanco.

## Overlay recipe

```dart
CallbackShortcuts(
  bindings: { SingleActivator(LogicalKeyboardKey.escape): onClose },
  child: Focus(
    autofocus: true,
    child: Material(
      color: AppColors.textPrimary.withValues(alpha: 0.45),
      child: OverlayMotion(child: /* card / drawer */),
    ),
  ),
);
```

## Verify

- Widget test: abrir overlay → `Escape` / botón cerrar
- Manual: Tab order lógico en desktop web
