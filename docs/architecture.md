# Arquitectura CRM Flutter (monorepo)

Referencia: skill `flutter-apply-architecture-best-practices` (UI / Data / Domain opcional) + capas reales del repo.

## Capas

```
apps/crm_app          → composition + features (View + ViewModel)
packages/ui           → kit de widgets + modelos de presentación (Opportunity, …)
packages/design_tokens→ Theme / spacing / radii
packages/crm_api      → ApiClient + *Api (services) + *Repository (DTO) + Result + Session
```

| Capa | Qué hay |
|------|---------|
| **Tokens** | `design_tokens` |
| **UI kit** | `packages/ui` (sin dependencia a `crm_api`) |
| **Data remoto** | `crm_api`: services → repositories → DTOs |
| **Sesión** | `Session` + `SessionProvider` (`crm_api/lib/src/config/session.dart`) |
| **Data app** | `crm_app/data/repositories/*_app_repository` (implementan `*DataSource`) + mappers |
| **DI** | `AppDependencies` + `AppScope` (InheritedWidget), construidos una vez en `main.dart` |
| **Presentation** | Una `*Page` (View) + un `*ViewModel` (`ChangeNotifier`) por feature |
| **Domain** | Sin carpeta `domain/`; modelos de presentación en `ui` |

## Flujo de datos

```
View (Page) ── AppScope.of(context) ──> AppDependencies
   │                                        │
   └── ViewModel(*DataSource interfaces) <──┘
                      │
          *AppRepository  ->  crm_api repositories  ->  ApiClient(SessionProvider)
```

- Los ViewModels dependen de **interfaces** (`OportunidadesDataSource`, `CatalogDataSource`, `ResumenDataSource`, `AgendaDataSource`), no de `crm_api`.
- Los tests inyectan fakes en memoria (`test/support/fakes.dart`) o un `MockClient` HTTP (`test/support/mock_api.dart`). **No hay ramas de test en `lib/`** (nada de `injectedRows`, `simulateLoadError`, `initialEvents`…).

## Sesión y login futuro

`ApiClient` lee credenciales de `SessionProvider.current` en cada request.

- Hoy: `ConfigSessionProvider` (`--dart-define=API_AUTH_TOKEN / API_USER_ID / API_CARNET`; si faltan, `ConfigSessionProvider.demo`, **único** lugar con credenciales por defecto).
- Con login: crear un `SessionProvider` que guarde el token devuelto por la API y pasarlo a `CrmApiContainer(config, session: …)`. No se toca ni repositorios ni ViewModels.

## Valores por defecto

- Etiquetas/valores de respaldo de la capa de datos: `data/data_defaults.dart`.
- Horario de agenda: `AgendaDate.firstHour` / `lastHour` (`ui`).
- Etapas y tonos de estatus: `StatusRules` (`ui`), único config local; todo lo demás sale de `dim-*`.

## Reglas

- View: layout + wiring; sin HTTP ni `import 'package:crm_api'`.
- ViewModel: estado + comandos; solo habla con `*DataSource`.
- `crm_api`: nunca importar `packages/ui`.
- `ui`: nunca importar `crm_api`.
- Status/dims: ver `.cursor/rules/api-status-contract.mdc`.

## Pendiente conocido

- `afterFilterSearch` en `NegociosLogradosViewModel` mantiene retardos artificiales de UX (400/500 ms).
- `DataSourceDebugBadge` es visible en producción.
- Credenciales de la demo se compilan en el build web vía `dart-define` hasta que exista endpoint de login.
