# Comparación visual piloto (`1:709`)

## Referencia Figma

- File: `yWSNfBKvJoN0jneNFSx6Nj`
- Node: `1:709` — `NegociosActivosUiState.listDefault`
- URL: https://www.figma.com/design/yWSNfBKvJoN0jneNFSx6Nj/aplicacion-sistematica?node-id=1-709
- PNG: `docs/inventario/refs/1-709.png`

## Flutter (prueba release)

```powershell
cd apps/crm_app
flutter build web --release
python -m http.server 8080 --bind 127.0.0.1 -d build/web
# captura → docs/inventario/refs/flutter-live.png
```

Assets embebidos (crops del PNG Figma): `packages/ui/assets/{logo_100,icon_waffle,icon_filter}.png`

## Match v1 (2026-11-30)

- Shell: header + sidebar + título + CTA derecha + filtro/buscar
- Logo `100` + waffle desde assets (no placeholder tipográfico)
- Tabla 11 filas mock alineada al frame
- Chips de estatus + Ver detalle en columna Acción

## Gaps restantes

- Tipografía Figma (Inter/Actor) → Material/sistema
- Densidad/paddings de celdas aún no 1:1 pixel
- `No logrado` en Figma a veces gris; token actual rosado
- Disco C: bajo (~2 GB libres) — preferir `build web --release` vs debug DDC
