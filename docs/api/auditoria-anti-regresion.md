# Auditoría anti-regresión (clase de bug «Status»)

Fecha: 2026-12-03 · Actor `OF-10421` · API/SQL locales UP en el momento del check.

## Qué pasó con Status (patrón)

No fue un “dropdown roto”. Fue un **desacople de contratos**:

1. UI Figma tenía 5 chips; API `dim-status` tiene **4**.
2. PATCH exige terna `acción × idStatus × idStatusEsp`; sin esp → **422** silencioso si la UI no mostraba el error.
3. Mapper trataba `idStatus == null` como “no cambió” y reutilizaba un esp incompatible.
4. Tras guardar a status 3/4 la fila **desaparece** de Activos (filtro correcto) → sensación de “no guardó”.

## Check vivo (esta sesión)

| Check | Resultado |
|-------|-----------|
| `dim-status` | 1 Por Contactar, 2 En Proceso, 3 Negocio Logrado, 4 Completado |
| Pares esp válidos en ternas | `1-1`, `2-2`, `2-3`, `3-4`, `4-5` |
| Gestiones Ana | 18; todas con `idReg` + `idStatusEsp`; **0 ternas inválidas** |
| Distribución actual | status1=2, 2=4, 3=8, 4=4 (QA previa movió filas; seed “ideal” ya no aplica) |

Defaults Flutter al cambiar status: `1→esp1`, `2→esp2`, `3→esp4`, `4→esp5` ⊆ ternas.

## Mapa de riesgos del mismo tipo

| Severidad | Riesgo | Por qué es como Status | Mitigación |
|-----------|--------|------------------------|------------|
| Alta | Enum UI ≠ catálogo API | Labels/IDs inventados | Solo `OpportunityStatusLabel.apiStatuses`; labels = `descripStatus` |
| Alta | Campo obligatorio oculto (`idStatusEsp`) | 422 / no persiste | `FormularioPatchRequest.toJson` siempre manda esp; tests de transición |
| Alta | Éxito falso sin `idReg` | UI cree que guardó | `updateGestion` / bulk → `Err` si falta idReg |
| Alta | Fuente lista ≠ KPI (`seguimiento` vs `gestiones`) | Conteos distintos | Negocios = `gestiones` (RN-051) |
| Media | Filtros default `OpportunityStatus.values` | Reintroduce Negociación legacy | Default → `apiStatuses` |
| Media | Agenda drag local | Cambia UI, no BD | Cablear PATCH visita o deshabilitar drag |
| Media | Embudo columna Negociación | Eje Figma inexistente | Dejar 0 + documentar; no inventar status |
| Media | Periodo Resumen ≠ gestiones | Divergencia multi-mes | Query periodo o documentar mes fijo |
| Baja | `copyWith` no puede poner `idStatus` a null | Estado crudo stale hasta reload | PATCH usa `statusIdFromUi`; reload tras save |
| Baja | Mock en fallbacks de página | Enmascara API caída | Badge MOCK/API; no silenciar errores de red |

## Gates que deben existir (y estado)

| Gate | Estado |
|------|--------|
| Test transiciones status → body PATCH | ✅ `status_change_patch_test.dart` |
| Test envelope siempre con `idStatusEsp` | ✅ |
| Test panel conserva `idReg` al Guardar | ✅ `edit_management_status_test.dart` |
| Test labels = dim-status | ✅ `patch_from_opportunity_test.dart` |
| Bulk no skipea sin idReg | ✅ repo (2026-12-03) |
| Filtros sin enum legacy | ✅ default `apiStatuses` |
| Contract test vivo vs `/dim-status` | ⬜ opcional CI con API up |
| Regla Cursor “no inventar status” | ✅ `.cursor/rules/api-status-contract.mdc` |

## Regla de oro para el equipo

> **La UI no define catálogos.** Primero `GET /dim-*` / OpenAPI; luego enum/labels/filters/PATCH.  
> Toda mutación que toque status manda **terna completa**.  
> Nunca `Ok` si no hubo escritura real en API.
