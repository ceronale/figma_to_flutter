# Arquitectura CRM Flutter (monorepo)

Referencia: skill `flutter-apply-architecture-best-practices` (UI / Data / Domain opcional) + capas reales del repo.

## Capas actuales

```
apps/crm_app          → composition + features (pantallas)
packages/ui           → kit de widgets + modelos de presentación (Opportunity, …)
packages/design_tokens→ Theme / spacing / radii
packages/crm_api      → ApiClient + *Api (services) + *Repository (DTO) + Result
```

| Capa | Qué hay | Estado |
|------|---------|--------|
| **Tokens** | `design_tokens` | ✅ Limpio |
| **UI kit** | `packages/ui` (sin dependencia a `crm_api`) | ✅ Frontera OK |
| **Data remoto** | `crm_api` services → repositories → DTOs | ✅ Bien separado |
| **Data app** | `crm_app/data/repositories/*_app_repository` + mappers | ✅ Adaptador mock↔API |
| **DI** | `CrmApiContainer` + `CrmApiScope` (InheritedWidget) | ⚠️ OK; repos app se recreaban en cada call |
| **Presentation** | `StatefulWidget` con lógica + `setState` | ❌ Falta MVVM (ViewModels) |
| **Domain** | No hay carpeta `domain/`; modelos viven en `ui` | ⚠️ Aceptable ahora; no mezclar DTOs en widgets |

## Scorecard vs best practices

| Práctica | Cumple | Nota |
|----------|--------|------|
| Separación packages (tokens / ui / api / app) | Sí | |
| Services sin lógica de negocio | Sí | `*Api` solo HTTP |
| Repositories como SoT + `Result` | Sí | |
| UI kit sin HTTP | Sí | |
| ViewModels (`ChangeNotifier`) por feature | **No** | Lógica en pages 300–600 líneas |
| Domain models inmutables dedicados | Parcial | `Opportunity` en `ui` (kit + dominio UI) |
| Una fuente de verdad por pantalla | Sí | App repos |
| Tests de mapper / PATCH | Sí | |
| Catálogos desde API dims | Parcial | Status sí; selects a veces dims |

## Deuda principal

1. **Fat views** — `NegociosActivosPage` (~580 LOC) mezcla carga, filtros, PATCH, overlays.
2. **Sin ViewModel** — incumple el skill del repo (MVVM).
3. **`_repo()` new en cada gesto** — anti-patrón DI (corregir: cache en scope/VM).
4. **Mocks dentro de `features/`** — mejor `data/mocks/` a medio plazo.
5. **`crm_api/lib/src/mappers` vacío** — mapeo UI está en app (`seguimiento_mapper`); OK, borrar carpeta vacía o usarla solo para DTO↔DTO.

## Target (incremental)

```
apps/crm_app/lib/
  data/           # scope, app repos, mappers, mocks
  features/
    negocios_activos/
      negocios_activos_page.dart      # View delgada
      negocios_activos_view_model.dart # ChangeNotifier
      …
```

Orden de migración: **Activos (piloto) → Logrados → Agenda → Resumen**.

## Reglas

- View: layout + wiring; no HTTP directo.
- ViewModel: estado + comandos; solo habla con app repositories.
- `crm_api`: nunca importar `packages/ui`.
- `ui`: nunca importar `crm_api`.
- Status/dims: ver `.cursor/rules/api-status-contract.mdc`.
