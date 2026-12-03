# Flujo operativo Figma → Flutter

## Antes de tocar código

1. ¿MCP Figma vivo? Si no → `FIGMA_TOKEN` + REST.
2. Abre el `node-id` (piloto default `1:709`). File Copy: `k60mIWTbpJTAzDhx23qwH2`.
3. Mira `docs/inventario/pantallas-copy.md` + `docs/05-ui-frontend-standard.md`.
4. UI: Material 3 + tokens; campos `AppTextField` / `AppSelectField`; shell adaptativo.

## Clasificar

| Resultado fingerprint | Acción |
|----------------------|--------|
| Coincide estado existente | Flag / enum en `NegociosActivosPage` |
| Vista distinta (KPIs, Agenda) | Feature nueva bajo `apps/crm_app/lib/features/` |
| Clon casi idéntico | No implementar — documentar como duplicado |

## Implementar

1. ¿Falta un token? → `packages/design_tokens` únicamente.
2. ¿Falta un instance Figma? → widget en `packages/ui` + entrada en `component-map.md` + use case Widgetbook.
3. Screen solo compone shell + kit + estado.
4. Auto layout → `Row`/`Column`.

## Verificar

1. `powershell -File tool/ci/check_no_raw_hex.ps1`
2. `flutter analyze` en packages/app
3. PNG Figma vs captura local (`docs/inventario/png-compare.md`)
4. Probar estados con la barra debug o Widgetbook

## Fingerprint

```powershell
$env:FIGMA_TOKEN = "figd_..."
node tool/figma/fingerprint.mjs
```

Respeta rate limits (el script espera entre batches).
