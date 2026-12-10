# Flutter ↔ sistematica (capa data)

Arquitectura ([Flutter guide](https://docs.flutter.dev/app-architecture/guide) + skill del repo):

```
UI (features) → apps/crm_app/lib/data/repositories (map → Opportunity)
              → packages/crm_api services (HTTP / envelope)
              → sistematica :8091
```

| Capa | Ubicación |
|------|-----------|
| HTTP + envelope + DTOs | `packages/crm_api` |
| Repos app + mappers UI | `apps/crm_app/lib/data/` |
| Widgets / `Opportunity` | `packages/ui` (presentation only) |

## Flags / actor seed

| Define | Default | Notas |
|--------|---------|--------|
| ~~`USE_MOCK_DATA`~~ | — | Eliminado: la app siempre usa API |
| `API_BASE` | `http://127.0.0.1:8091` | alias legacy `API_BASE_URL` |
| `API_AUTH_TOKEN` | `Bearer local` | local acepta cualquier Bearer |
| `API_USER_ID` | `ana.torres@example.com` | query `correo` |
| `API_CARNET` | `OF-10421` | path oficiales |

```powershell
flutter run -d chrome `
  --dart-define=USE_MOCK_DATA=false `
  --dart-define=API_BASE=http://127.0.0.1:8091 `
  --dart-define=API_AUTH_TOKEN=Bearer local `
  --dart-define=API_USER_ID=ana.torres@example.com `
  --dart-define=API_CARNET=OF-10421
```

## Done piloto (Negocios activos)

- [x] `ApiClient` + `infoMsg`/`meta`/`code:0`
- [x] `OportunidadesAppRepository` mock ↔ `GET …/seguimiento-clientes`
- [x] Mapper → `Opportunity` (status por `idStatus` 1–4 + texto)
- [x] Loading / empty / error (`CrmLoading`, `CrmEmptyState`, `CrmErrorState`)
- [ ] Alta prospecto / edit / drawer / resumen / agenda (siguiente)

**No usar** `GET /clientes/{id}` con ids del seed (RN-068 vs guiones).

## Cómo agregar endpoint

1. Service/DTO en `packages/crm_api` si es HTTP nuevo.
2. Repo + mapper en `apps/crm_app/lib/data/`.
3. Pantalla: ViewModel con `*DataSource` obtenido de `AppScope.of(context)` (ver `docs/architecture.md`).
4. Test `MockClient` o widget con `USE_MOCK_DATA=true`.

Ver también: [`sistematica.md`](./sistematica.md), [`plan-mapeo-flutter.md`](./plan-mapeo-flutter.md), [`smoke-results.md`](./smoke-results.md).
