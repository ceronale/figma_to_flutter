# Feedback unificado (toast, alerta, errores API)

Una sola forma de avisar al usuario. No usar `SnackBar`, `showDialog` ad hoc ni `Text` rojo suelto.

## Qué usar y cuándo

| Situación | Componente | Dónde |
|---|---|---|
| Algo se hizo (crear, guardar, mover) | Toast `success` | `FeedbackSink.success` |
| Acción fallida sin formulario abierto (detalle, mover cita) | Toast `error` (+ Reintentar si es de red/servidor) | `FeedbackSink.failure` |
| Aviso no bloqueante (catálogos incompletos, conflicto de agenda) | Toast `warning` | `FeedbackSink.warning` |
| Error dentro de un modal o panel | `AppAlert` inline (sin toast duplicado) | `submitError`, `submitErrorTitle`, `onDismissError` |
| Recarga fallida con datos ya visibles | `CrmRefreshAlert` (conserva filas, Reintentar) | página |
| Primera carga fallida | `CrmErrorState` (pantalla completa, Reintentar) | página |
| Mensaje informativo fijo | `CrmBanner` (usa `AppAlert`) | página |

## Piezas

- `packages/design_tokens`: `success`, `warning`, `error` (+ `*Soft`). Nada de `Color(0x…)` en apps/ui.
- `packages/ui`: `AppFeedback`, `AppFeedbackController` (cola, máx. 3), `AppFeedbackHost` (toast arriba a la derecha en desktop, abajo en móvil; pausa al pasar el mouse; `liveRegion`), `AppAlert`, `CrmRefreshAlert`. `ui` no conoce la API.
- `apps/crm_app/lib/core/feedback`:
  - `ApiErrorPresenter.present(error)` convierte `ApiException` en título + mensaje en español (`fieldErrors` → "Campo: detalle", 401/403/404/5xx, red) y dice si es reintentable.
  - `FeedbackSink` (interfaz) y `ControllerFeedbackSink` (producción). Los ViewModels solo dependen de la interfaz.
  - `FeedbackMessages`: textos de éxito/aviso en un solo archivo.
- Se inyecta por `AppDependencies.feedback`; `main.dart` envuelve la app con `AppFeedbackHost`.

## Cómo añadir feedback a un proceso nuevo

1. En el VM: `final result = await source.hacer(...)`.
2. `result.when(ok: (_) => feedback.success(FeedbackMessages.x, title: FeedbackMessages.xTitle), err: (e) => feedback.failure(e, fallback: '…', onRetry: () => hacer(...)))`.
3. Si hay formulario abierto, guarda `ApiErrorPresenter.present(e)` en `submitError`/`submitErrorTitle` y pásalo al widget (no toast).
4. Test: `fakeDependencies(feedback: RecordingFeedbackSink())` y verifica `successes` / `warnings` / `errors` / `retries`.

## Reglas

- Los mensajes salen de la API (`message`, `errors[]`) vía el presenter; nunca mostrar `toString()` de una excepción.
- Un solo aviso por evento: modal ⇒ inline; fuera de modal ⇒ toast.
- Toast: auto-cierre (éxito 4 s, error 8 s), se puede cerrar, anuncia a lectores de pantalla, respeta `AppMotion.reduce`.
