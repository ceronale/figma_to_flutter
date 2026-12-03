---
name: figma-to-flutter
description: >-
  Translate Figma frames into Flutter using this repo's tokens, UI kit, and
  state inventory. Use when implementing a Figma node, adding a CRM screen
  state, or syncing design to Flutter. Prefer REST+PAT when MCP is down.
---

# Figma → Flutter (este repo)

## Contrato

```
node-id → clasificar (estado vs pantalla nueva) → tokens → packages/ui → page → verify PNG
```

Nunca: N rutas por N frames con el mismo nombre. Nunca `Color(0x…)` fuera de `packages/design_tokens`.

## Acceso a Figma

1. Si MCP Figma responde: `get_design_context` + screenshot (+ `get_variable_defs` si aplica). Incluir skill `figma-design-to-code` en `skillNames`.
2. Si MCP falla (`terminated` / no tools): REST + `FIGMA_TOKEN`.
   - File key default: ver `.agents/flutter-profile.yaml`
   - `GET /v1/files/:key/nodes?ids=&depth=`
   - `GET /v1/images/:key?ids=&format=png`
3. Regenerar inventario: `node tool/figma/fingerprint.mjs` (requiere `FIGMA_TOKEN`).

## Clasificación de frames

1. Leer `docs/inventario/estados-negocios-activos.md` y `docs/inventario/component-map.md`.
2. Si el nombre se repite: fingerprint (instances, textos, altura) → mapear a enum de estado existente.
3. Solo crear pantalla nueva si el fingerprint es una vista distinta (ej. dashboard KPIs `1:7152` vs tabla).

## Mapeo layout

| Figma | Flutter |
|-------|---------|
| Auto layout vertical | `Column` |
| Auto layout horizontal | `Row` |
| gap | spacing token |
| padding | `Padding` + token |
| Hug | `MainAxisSize.min` |
| Fill | `Expanded` |
| Absolute | `Stack` solo con solape real |
| Instance | widget en `packages/ui` |
| Variant | parámetro / enum |

## Implementación

1. Resolver colores/spacing/type vía `packages/design_tokens` (`Theme.of` / extensions).
2. Reusar widgets de `packages/ui` antes de crear nuevos.
3. Datos mock tipados — no congelar copy de Figma como layout.
4. Añadir/actualizar story Widgetbook con `designLink` al node-id.
5. Bajar PNG del node y comparar visualmente con el render.

## UI standard

Seguir `docs/05-ui-frontend-standard.md`: Material 3, `AppBreakpoints`, `AppTextField`/`AppSelectField`, motion 150–220ms, shell adaptativo.

## Done

- [ ] Estado o pantalla clasificada en inventario
- [ ] Sin hex sueltos en `apps/` / `packages/ui`
- [ ] Story o screen runnable
- [ ] Evidencia visual (PNG Figma vs UI) mencionada en el PR/resumen
- [ ] Responsive / campos / a11y mínimos del estándar UI
