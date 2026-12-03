---
name: flutter-web-desktop-crm
description: >-
  Target Flutter Web + Windows CRM desktop layouts (1920 shell, dense tables,
  keyboard). Use when implementing Mercantil CRM screens, comparing Figma
  1920×1080, or tuning web/Windows builds.
---

# Flutter Web + Windows CRM

## Target

- Primary: **Web** + **Windows**, canvas 1920×1080 (Figma frames)
- Secondary: anchos menores vía `AppBreakpoints` (drawer / rail)

## Workflow

1. Clasificar frame (`docs/inventario/pantallas-copy.md`) → pantalla o paso.
2. Componer en `CrmShell` + feature page; estados con enum, no N routes.
3. Densidad desktop: tablas, drawers 380–420px, CTA pill a la derecha.
4. Verificar:
   - `flutter analyze` (packages + app)
   - `flutter test` (widget smoke)
   - `flutter build web --release` si hay que capturar PNG
   - Comparar `docs/inventario/refs/*.png`

## Build notes

- Disco bajo: preferir **release web** a `flutter run` debug DDC.
- Assets de marca en `packages/ui/assets` (package: `ui`).
- No bloquear orientación; CRM es ventana redimensionable.

## Pair with

- `figma-to-flutter` (diseño → código)
- `flutter-build-responsive-layout` (oficial)
- `flutter-material3-ui`
