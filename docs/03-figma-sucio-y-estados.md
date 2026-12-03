# Figma “sucio”: mismo nombre, distintos estados

## El problema

En `aplicacion-sistematica` hay **~32 frames** llamados igual:

`Detalle del Cliente — Todos los clientes`

y varias `Agenda del CRM · Citas agendadas`.

En diseño esto suele significar: **la misma pantalla con distinto estado** (filas, chips de estatus, modal abierto, filtro activo, empty, etc.). El nombre no discrimina. Un agente ingenuo genera 32 pantallas Flutter.

## Hasta dónde se puede llegar igual

Con REST (sin MCP) se puede:

1. Listar todos los `node-id` top-level.
2. Bajar el árbol (`/nodes?depth=6..8`) de cada uno.
3. **Fingerprinting** automático:
   - textos únicos (estatus, títulos de modal, CTAs)
   - instances presentes (`Estatus`, `Buscador`, overlays)
   - colores / badges dominantes
   - altura del frame (1107 vs 1080 a veces = contenido extra)
   - hash estructural (conteo de TEXT/FRAME/INSTANCE)
4. Bajar PNG (`/images`) y comparar visualmente los que el fingerprint marque como distintos.
5. Colapsar a **1 pantalla + N estados** documentados.

Con MCP (cuando funcione): mismo flujo, más cómodo con `get_metadata` + screenshot por nodo.

## Lo que no se puede adivinar solo por el nombre

- Qué variante es “default” para producción
- Si dos frames son duplicados exactos (copy-paste muerto)
- Flujos de navegación entre estados (hace falta prototipo o anotación)

## Modelo mental correcto en Flutter

```dart
enum NegociosActivosUiState {
  listDefault,
  filterOpen,
  rowStatusEnAnalisis,
  rowStatusNegociacion,
  // ...
  detailDrawerOpen, // si aplica
}

class NegociosActivosPage extends StatelessWidget {
  const NegociosActivosPage({required this.state, ...});
  final NegociosActivosUiState state;
  // Un solo widget; el estado cambia datos / overlays / chips
}
```

En Figma, lo ideal a mediano plazo:

- Un **component set** `NegociosActivos` con variantes `state=...`
- o al menos renombrar frames: `NegociosActivos / filtro-abierto`

Mientras el archivo esté así, **el inventario de estados es parte del pipeline**, no un nice-to-have.

## Heurística de dedupe (para scripts)

| Señal | Interpretación |
|-------|----------------|
| Mismos textos + mismos conteos de nodos | Duplicado → ignorar |
| Mismos layout, cambian chips/estatus en filas | Mismo screen, dataset/estado de fila |
| Aparece frame modal / drawer extra | Estado overlay |
| Sidebar item distinto resaltado | Otra ruta de navegación (otra “página”) |
| Solo cambia una celda | No merece frame nuevo en código |

## Regla para el agente

> Si varios frames comparten nombre, **no implementar N pantallas**.  
> Fingerprint → agrupar → implementar 1 screen + estados explícitos.  
> Pedir confirmación humana del estado “default” y de los estados a cubrir en v1.
