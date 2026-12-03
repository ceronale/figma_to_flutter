# Skills y herramientas

Inventario de lo que conviene usar (y qué hace cada pieza) para este repo.

## Capas

```
Figma file
   │
   ├─ MCP (ideal) ── get_design_context / get_variable_defs / screenshot / Code Connect
   │                    └─ skill oficial figma-design-to-code
   │
   └─ REST + PAT (plan B en este entorno) ── /files /nodes /images /styles /variables
                                              └─ scripts locales + skill del repo
   │
   ▼
Tokens Dart (figma_sync / figmage / generador propio)
   │
   ▼
UI package (widgets) + Code Connect o mapa YAML
   │
   ▼
App screens + Widgetbook + goldens / a11y
```

## Skills oficiales Figma (plugin Cursor)

Ruta local típica: `~/.cursor/plugins/cache/cursor-public/figma/.../skills/`

| Skill | Uso |
|-------|-----|
| `figma-design-to-code` | **Obligatorio** antes de `get_design_context`. Screenshot como blanco visual; reusar componentes/tokens; Code Connect; bajar assets |
| `figma-code-connect` | Mapear componentes publicados → snippets (`.figma.ts`). Org/Enterprise |
| `figma-generate-library` | Construir librería de design system en Figma |
| `figma-use` | Edición / validación vía Plugin API |
| `figma-swiftui` | Referencia de design↔code (patrón análogo a Flutter) |

Reglas clave de `figma-design-to-code`:

1. Pedir screenshot con el primer `get_design_context`
2. Si la respuesta es sparse → `get_metadata` + hijos en paralelo
3. React+Tailwind = prototipo de referencia, no pegar tal cual
4. No dejar URLs temporales de Figma en el código

## Skills / plugins Flutter (ecosistema)

| Fuente | Qué aporta |
|--------|------------|
| [VGV Figma→Flutter skill](https://verygood.ventures/blog/figma-to-flutter-claude-code-skill-golden-tests/) | 6 fases: fetch → map tokens → widgets idiomatic → loop visual → goldens opcionales → Widgetbook |
| [VGV AI Flutter Plugin](https://verygood.ventures/resources/flutter-ai-engineering/) | 15 skills (theming, a11y, testing, arquitectura). Figma-to-code a escala también en Arcana (partners) |
| [figma-to-widget](https://github.com/draz26648/flutter_claude_skills/blob/main/plugins/flutter-design-fidelity/skills/figma-to-widget/SKILL.md) | Tabla Auto Layout→Flutter; profile YAML del proyecto; no `Stack` por defecto |
| [FlutterYard](https://github.com/KarimEbrahemAbdelaziz/FlutterYard) | `/design-system` + `/figma-to-widget` (tokens → widget → story → goldens) |
| [Widgetbook design system 2026](https://www.widgetbook.io/blog/custom-design-system) | MCP + tokens semánticos + skill Widgetbook v4 + lints anti-hex |

## Tools MCP Figma (cuando el canal funciona)

| Tool | Para qué |
|------|----------|
| `get_design_context` | Árbol + referencia de código + screenshot |
| `get_variable_defs` | Nombres de variables del selection |
| `get_screenshot` | Blanco visual |
| `get_metadata` | Mapa ligero si el nodo es enorme |
| `get_code_connect_map` / `add_code_connect_map` | Mapeo componentes |
| `search_design_system` | Buscar en librerías |

Best practices oficiales: [MCP server best practices](https://help.figma.com/hc/en-us/articles/34855090823063-MCP-server-best-practices).

## REST API (plan B — activo aquí)

Con `FIGMA_TOKEN` (`X-Figma-Token`):

| Endpoint | Uso |
|----------|-----|
| `GET /v1/files/:key?depth=n` | Inventario de páginas/frames |
| `GET /v1/files/:key/nodes?ids=&depth=` | Árbol profundo de un estado |
| `GET /v1/images/:key?ids=&format=png` | Renders para comparación visual |
| `GET /v1/files/:key/styles` | Estilos publicados |
| `GET /v1/files/:key/components` | Componentes publicados |
| `GET /v1/files/:key/variables/local` | Variables (scope `file_variables:read`, a menudo Enterprise) |

Sin MCP igual se puede: inventariar, fingerprinter estados, bajar PNG, generar tokens si hay JSON exportado.

## Paquetes Dart

| Paquete | Rol |
|---------|-----|
| `figma_sync` | fetch JSON + generate colors/text styles |
| `figmage` | package de tokens + modes + ThemeExtension |
| `widgetbook` | catálogo + review |
| `alchemist` | goldens multiplataforma (estilo VGV) |

## Qué debemos crear en este repo

1. **Skill del proyecto** `.cursor/skills/figma-to-flutter/SKILL.md` — flujo local (MCP si hay, si no REST)
2. **Rules** `.cursor/rules/figma-flutter.mdc` — no hex, Auto Layout first, reusar UI package
3. **Mapa de estados** `docs/inventario/` — frames homónimos → estado real
4. **Profile** `.agents/flutter-profile.yaml` — dónde viven tokens y widgets (patrón figma-to-widget)

## Limitaciones observadas (esta máquina)

- Plugin `plugin-figma-figma`: OAuth Connected en Figma, pero Cursor loguea `streamableHttp … terminated` → tools no usables.
- Workaround validado: PAT + REST + `/images`.
- Variables API: 403 sin scope `file_variables:read` en el token usado.
