# Refs PNG (Figma → compare)

File: `yWSNfBKvJoN0jneNFSx6Nj`. Regenerar:

```powershell
$env:FIGMA_TOKEN = (Get-Content ..\..\..\.env | ? { $_ -match '^FIGMA_TOKEN=' }) -replace '^FIGMA_TOKEN=',''
node tool/figma/download_refs.mjs
```

## Presentes

| Archivo | node | Uso |
|---------|------|-----|
| `1-709.png` | `1:709` | Negocios activos — listDefault (**piloto**) |
| `1-1057.png` | `1:1057` | Filtros / modal “Criterios de búsqueda” |
| `1-4582.png` | `1:4582` | Lista + paginado |
| `1-7411.png` | `1:7411` | Banner “te recomendamos” |
| `1-8153.png` | `1:8153` | Panel / detalle extra |
| `1-9826.png` | `1:9826` | Modal Añadir prospecto |
| `1-10247.png` | `1:10247` | Menú opciones por fila |
| `1-10650.png` | `1:10650` | Alerta en fila |
| `1-11825.png` | `1:11825` | Modal Añadir prospecto (alt) |
| `1-7152.png` | `1:7152` | **Resumen** dashboard KPIs |
| `1-7281.png` | `1:7281` | Mismo dashboard (duplicado) |
| `1-7763.png` | `1:7763` | Lista + drawer **Detalle del cliente** |
| `1-12627.png` … `1-12653.png` | pipeline | Componentes embudo (no full-page) |
| `flutter-live.png` | — | Captura Flutter release |

## Agenda (MCP)

| Archivo | node | Uso |
|---------|------|-----|
| `1-12660.png` | `1:12660` | Agenda — citas del día + semana |
| `1-12835.png` | `1:12835` | Agenda — panel “Reserva de cita” |
| `1:13045`…`1:13797` | estados/duplicados Agenda | bajar solo si hace falta |

MCP remoto OK (Starter Full ≈ 20 tool calls/mes). Preferir screenshots MCP solo para nodos canónicos.
