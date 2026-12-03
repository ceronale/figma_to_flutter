# Catálogo de skills del repo

Skills en `.cursor/skills/`. El agente las carga según `description` o si las pides por nombre.

## Del producto (Figma → Flutter CRM)

| Skill | Para qué |
|-------|----------|
| `figma-to-flutter` | Pipeline node → tokens → ui → page → PNG |
| `flutter-web-desktop-crm` | Web/Windows 1920, shell CRM, builds |
| `flutter-material3-ui` | Material 3 + kit `packages/ui` + tokens |
| `flutter-forms-a11y` | Campos, focus, Escape, tooltips |
| `flutter-motion-overlays` | PageFade / OverlayMotion / reduce-motion |

## Oficiales Flutter/Dart ([flutter/skills](https://github.com/flutter/skills))

| Skill | Para qué |
|-------|----------|
| `flutter-build-responsive-layout` | LayoutBuilder / breakpoints / no device-type |
| `flutter-fix-layout-issues` | Overflow / unbounded height |
| `flutter-add-widget-test` | WidgetTester |
| `flutter-apply-architecture-best-practices` | Capas UI / Logic / Data |
| `flutter-setup-declarative-routing` | go_router (cuando haya deep links) |
| `dart-run-static-analysis` | analyze + dart fix |

## Docs hermanas

- `docs/05-ui-frontend-standard.md` — estándares UI
- `docs/inventario/pantallas-copy.md` — pantallas Copy Figma
- `.cursor/rules/figma-flutter.mdc` — reglas siempre-on

## Cómo usar

En el chat: *“usa flutter-material3-ui y flutter-build-responsive-layout”*  
o describe la tarea (responsive / overflow / widget test) y el agente debería enganchar la skill.
