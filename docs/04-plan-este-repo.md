# Plan para este repo (piloto `aplicacion-sistematica`)

File key: `yWSNfBKvJoN0jneNFSx6Nj`

## Hallazgos del archivo

- CRM desktop 1920×1080, look Power Apps / Mercantil.
- Shell fija: header azul + sidebar + contenido.
- Instances útiles: `Botones genérico`, `Buscador/Top`, `Filtro`, `Estatus`, `Editar`, `Títulos`.
- 0 estilos publicados, 0 componentes publicados en API → design system informal.
- Tokens implícitos: `#004e9b` / `#05219e`, `#f7f7f7`, `#333`/`#666`, border `#c8c8c8`, radius `4`, gaps `8/10/24`, Roboto 12/14.
- Muchas pantallas = mismos nombres con estados distintos (ver `03-figma-sucio-y-estados.md`).

## Fases

### Fase 0 — Acceso (hecho / parcial)

- [x] Lectura por REST + PAT
- [ ] MCP estable en Cursor (bloqueado por `terminated`)
- [ ] Token con `file_variables:read` **o** export JSON de variables a mano
- [ ] Rotar PAT expuesto en chat

### Fase 1 — Inventario de estados

- [ ] Script que liste frames + fingerprint (textos, instances, hash)
- [ ] Tabla `docs/inventario/estados.md`: node-id → estado canónico
- [ ] Elegir default + 3–5 estados v1 (ej. lista, filtro, 2 chips de estatus, agenda día)

### Fase 2 — Tokens

- [ ] Congelar paleta/spacing/type en `packages/design_tokens` (aunque sea semi-manual al inicio)
- [ ] `ColorScheme` + `ThemeExtension` + `AppSpacing`
- [ ] Lint / grep anti-hex en app UI

### Fase 3 — UI kit mínimo

Widgets en `packages/ui` (nombres alineados a Figma cuando existan instances):

1. `AppHeader`
2. `AppSidebar`
3. `AppPrimaryButton` (`Botones genérico`)
4. `AppSearchField` / `AppFilter`
5. `StatusChip` (`Estatus`)
6. `DataTableRow` / opportunity row
7. `AgendaDayCard` + slot de calendario (después)

Cada uno: Widgetbook use case + (opcional) golden.

### Fase 4 — Pantalla piloto

- [ ] `NegociosActivosPage` con enum de estados (no 32 routes)
- [ ] Comparar PNG Figma vs render Flutter
- [ ] Documentar gaps (fuentes Actor/Inter mezcladas, etc.)

### Fase 5 — Codificar el proceso

- [ ] Skill `.cursor/skills/figma-to-flutter/SKILL.md`
- [ ] Rule `.cursor/rules/figma-flutter.mdc`
- [ ] Profile `.agents/flutter-profile.yaml`
- [ ] Cuando MCP vuelva: activar path MCP; mantener REST como fallback

## Criterio de éxito

Una persona (o agente) puede tomar un `node-id` nuevo del mismo CRM, clasificarlo como estado de una pantalla existente o como pantalla nueva, y producir un PR con tokens + widgets reutilizados + evidencia visual — sin pegar hex ni clonar el frame entero.
