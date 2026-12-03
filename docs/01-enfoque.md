# Enfoque Figma → Flutter (vanguardista)

## Qué no funciona

| Camino | Por qué falla en producción |
|--------|-----------------------------|
| Screenshot → “hazme Flutter” | Ve píxeles, no tokens, componentes, estados ni datos |
| Locofy / FlutterFlow / Visual Copilot “tal cual” | Código literal, sin `ThemeData`, sin tus widgets, sin tests |
| Generar toda la pantalla de un frame enorme | Truncado, `Stack`/`Positioned`, duplicación |

## Qué sí funciona

Cuatro contratos, en orden:

### 1. Tokens

En Figma: primitivos (`blue-500`) + semánticos (`text-primary`, `surface`) + modos light/dark.

En Flutter:

- Semánticos de color → `ColorScheme`
- Tipografía → `TextTheme`
- Extra (success, radius, spacing) → `ThemeExtension`

Generación (no a mano):

- `figma_sync`: JSON commiteado → Dart (recomendado si no hay Enterprise)
- `figmage`: paquete `ThemeExtension` (aún `0.1.0-dev`)

CI: regenerar y fallar si el Dart no coincide; grep que prohíbe `Color(0x…)` fuera de generados.

### 2. Componentes antes que pantallas

Cada pieza repetida en Figma = un widget Dart.

- Variantes Figma → parámetros / enums (un widget, no cuatro)
- Auto layout → `Row` / `Column` (nunca coords absolutas salvo solape real)
- Preferir Material tematizado (`FilledButton`, `ListTile`) antes de `Container` custom

**Code Connect** (label `Flutter`) mapea componente Figma → widget real. El agente reusa `AppButton` en vez de reinventarlo. Requiere plan Org/Enterprise + componentes **publicados**.

Sin Code Connect: tabla en repo + reglas del agente (`AGENTS.md` / `.cursor/rules`).

### 3. Pantallas con agente + contexto estructurado

Fuente de verdad: **MCP Figma** (`get_design_context` + `get_variable_defs` + screenshot) **o**, si MCP falla, **REST API** (`/files`, `/nodes`, `/images`) + PAT.

El output React+Tailwind del MCP es **referencia**, no código final. Se traduce a Flutter reusando tokens y componentes del proyecto.

Selección pequeña: un componente o un bloque lógico, no el canvas entero.

### 4. Verificación

1. Render local vs screenshot Figma (loop visual)
2. Widgetbook use cases con `designLink`
3. Golden tests (Alchemist) solo en piezas estables
4. Accesibilidad: `meetsGuideline` en el mismo `flutter test`
5. Review humana del diff visual

## Mapeo layout (regla dura)

| Figma | Flutter |
|-------|---------|
| Auto layout vertical | `Column` |
| Auto layout horizontal | `Row` |
| gap | `spacing` / `Gap` |
| padding | `Padding` + token |
| Hug | `MainAxisSize.min` |
| Fill | `Expanded` |
| Fixed | `SizedBox` solo si el diseño lo exige |
| Absolute | `Stack` + `Positioned` — último recurso |
| Instance | widget existente |
| Variant | parámetro |

## Orden de trabajo en un archivo real

1. Auditar Figma (variables, estilos, componentes publicados, frames repetidos)
2. Extraer / normalizar tokens
3. Componentizar 5–10 piezas núcleo
4. Una pantalla piloto
5. Codificar skill + rules del repo para que la siguiente pantalla salga igual
