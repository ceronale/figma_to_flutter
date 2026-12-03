# Smoke API local — resultados

Fecha: 2026-12-02. Actor seed: `OF-10421` / `ana.torres@example.com`.  
Script: `tool/api/smoke-endpoints.ps1`.

## Resumen

| Capa | Resultado |
|------|-----------|
| Smoke `tool/api/smoke-endpoints.ps1` | **32/32 PASS** (con `periodo=2026-11`) |
| Health / OpenAPI | OK |
| Dims (10 endpoints) | OK — datos seed presentes |
| Oficiales 1–7 | OK con datos |
| Totales | OK **con** `periodo=YYYY-MM` (obligatorio) |
| Agenda / formularios / satélites cliente | OK |
| `GET /clientes/{idClte}` | **Omitido del smoke** — falla con seed (normalize vs guiones) |
| Suite Maven (`docker compose --profile test`) | **383 tests, 0 failures** |

## Payloads útiles (muestra)

- `GET …/totales?periodo=2026-11` → `totalClientesCartera=2`, `totalAccionesPeriodo=2`
- `…/seguimiento-clientes` → 2 filas (J-30111222-3, V-14555666-7) con acción/status/monto
- `…/oportunidades` → 2 filas
- `…/visitas-mensuales` → 2 visitas (`indicAgenda` true/false)

## Gaps encontrados

1. **`periodo` obligatorio** en `/oficiales/{carnet}/totales` (máx 7 chars, ej. `2026-11`).
2. **`GET /clientes/{id}`** normaliza ID quitando guiones (RN-068 → `V145556667`) pero el seed guarda `V-14555666-7` → 404. Listados/cartera/satélites sí funcionan con el id con guiones en query.
3. Docker Desktop puede entrar en **read-only filesystem** bajo carga; si pasa, reiniciar Docker Desktop + `wsl --shutdown` y volver a levantar el stack.

Maven OK:

```powershell
cd api\_extract\sistematica
docker compose --profile test run --rm sistematica-appl-test
# → Tests run: 383, Failures: 0, Errors: 0, Skipped: 0
```

## Re-smoke

Con API healthy:

```powershell
powershell -File tool/api/smoke-endpoints.ps1
```
