# Pantallas canónicas (~6)

Fuente: fingerprint + PNGs en `docs/inventario/refs/`. File `yWSNfBKvJoN0jneNFSx6Nj`.

| # | screenId | Qué es | node canónico | PNG | Notas |
|---|----------|--------|---------------|-----|-------|
| 1 | `resumen` | Dashboard KPIs + tabla embudo | `1:7152` | `1-7152.png` | Sidebar “Resumen” |
| 2 | `negociosActivos` | Tabla oportunidades | `1:709` | `1-709.png` | **Piloto**; ver estados abajo |
| 3 | `detalleCliente` | Drawer detalle sobre lista | `1:7763` | `1-7763.png` | Overlay de (2), no route aparte |
| 4 | `agenda` | Citas del día + semana | `1:12660` | `1-12660.png` | Sidebar “Agenda”; estados: list / `agendar` (`1:12835`) |
| 5 | `pipelineCards` | Embudo por etapa | `1:12627`… | `1-12627.png`… | Componentes, no shell completo |
| 6 | `altaProspecto` | Form alta | `1:9826` | `1-9826.png` | Modal sobre (2) |

`negociosLogrados` (sidebar) aún sin PNG dedicado claro; varios frames reusan el shell de activos.

## Estados de `negociosActivos` (PNG)

| uiState | node | PNG |
|---------|------|-----|
| `listDefault` | `1:709` | `1-709.png` |
| `filtersExpanded` | `1:1057` | `1-1057.png` (modal criterios) |
| `listWithPagination` | `1:4582` | `1-4582.png` |
| `bannerRecommend` | `1:7411` | `1-7411.png` |
| `detailOrExtraPanel` | `1:8153` | `1-8153.png` |
| `addProspectModal` | `1:9826` | `1-9826.png` |
| `rowMenuOpen` | `1:10247` | `1-10247.png` |
| `alertOnRow` | `1:10650` | `1-10650.png` |

Índice máquina: `refs/index.json`. Script: `tool/figma/download_refs.mjs`.
