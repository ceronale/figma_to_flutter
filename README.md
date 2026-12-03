# figma_to_flutter

Pipeline **Figma → Flutter** para el CRM `aplicacion-sistematica`.

## Principio

```
tokens → packages/ui → NegociosActivosPage(estados) → verificar PNG
```

No copies 32 frames con el mismo nombre. Inventario: [docs/inventario/estados-negocios-activos.md](docs/inventario/estados-negocios-activos.md).

## Setup

1. Flutter SDK (si no está en PATH):

```powershell
$env:PATH = "C:\Users\alexa\flutter\bin;$env:PATH"
```

2. Token Figma (nunca en git):

```powershell
copy .env.example .env
# edita FIGMA_TOKEN
$env:FIGMA_TOKEN = "figd_..."
```

3. Dependencias:

```powershell
cd packages/design_tokens; flutter pub get
cd ../ui; flutter pub get
cd ../crm_api; flutter pub get
cd ../../apps/crm_app; flutter create . --platforms=web,windows; flutter pub get
cd ../widgetbook_app; flutter create . --platforms=web,windows; flutter pub get
```

Capa API: [docs/api/flutter-client.md](docs/api/flutter-client.md). API local + actor seed `OF-10421` (sin modo mock).

## Correr el piloto (`1:709`)

```powershell
cd apps/crm_app
flutter run -d chrome
# o: flutter run -d windows
```

La barra inferior de chips cambia estados UI (`listDefault`, `filtersExpanded`, `addProspectModal`, …).

Widgetbook:

```powershell
cd apps/widgetbook_app
flutter run -d chrome
```

## Flujo agente (tranquilo)

1. Cargar skill `.cursor/skills/figma-to-flutter` + profile `.agents/flutter-profile.yaml`
2. Clasificar `node-id` con inventario / `node tool/figma/fingerprint.mjs`
3. Reusar `packages/design_tokens` + `packages/ui` (mapa en `docs/inventario/component-map.md`)
4. Implementar estado o widget — no hex sueltos
5. Comparar PNG Figma vs UI (`docs/inventario/png-compare.md`)
6. Criterio PR: tokens only, inventory updated if new state, visual note

## Guard anti-hex

```powershell
powershell -File tool/ci/check_no_raw_hex.ps1
```

## Docs

| Doc | Contenido |
|-----|-----------|
| [docs/01-enfoque.md](docs/01-enfoque.md) | Enfoque vanguardista |
| [docs/02-skills-y-herramientas.md](docs/02-skills-y-herramientas.md) | Skills / MCP / REST |
| [docs/03-figma-sucio-y-estados.md](docs/03-figma-sucio-y-estados.md) | Frames homónimos |
| [docs/04-plan-este-repo.md](docs/04-plan-este-repo.md) | Plan del piloto |
| [docs/api/sistematica.md](docs/api/sistematica.md) | Backend API `sistematica` (contrato + endpoints) |
| [docs/api/plan-mapeo-flutter.md](docs/api/plan-mapeo-flutter.md) | Plan mapeo API ↔ pantallas Flutter |
| [docs/FLUJO.md](docs/FLUJO.md) | Cómo operar el día a día |

## Acceso Figma

MCP Cursor puede fallar (`streamableHttp terminated`). Plan B: REST + PAT. Rotar cualquier token expuesto en chat.
