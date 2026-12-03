---
name: flutter-motion-overlays
description: >-
  Add purposeful Flutter page and overlay motion (AnimatedSwitcher, fade/slide)
  with reduced-motion support. Use when animating navigation, modals, drawers,
  or polishing CRM transitions.
---

# Flutter motion + overlays

## Durations (`AppMotion`)

| Caso | Duration | Helper |
|------|----------|--------|
| Cambio de página | 220ms | `PageFadeBody` |
| Modal / drawer | 200ms | `OverlayMotion` |
| Micro (hover/rail) | 150ms | `AnimatedContainer` + `AppMotion.fast` |

Curvas: enter `easeOutCubic`, exit `easeIn`.

## Rules

1. Si `AppMotion.reduce(context)` → `Duration.zero` / sin tween.
2. Preferir **opacity + translate** (barato) sobre layout animado pesado.
3. Un solo `AnimationController` compartido solo si hay coreografía compleja; si no, helpers del kit.
4. No animar “por decorar”: cada motion comunica entrada/salida o jerarquía.

## Page swap

```dart
PageFadeBody(
  child: KeyedSubtree(key: ValueKey(navItem), child: page),
)
```

## Drawer from right

```dart
OverlayMotion(slideFromRight: true, child: ClientDetailDrawer(...))
```

## Pair with

- `flutter-forms-a11y` (Escape / focus)
- `flutter-material3-ui` (widgets del kit)
- `docs/05-ui-frontend-standard.md`
