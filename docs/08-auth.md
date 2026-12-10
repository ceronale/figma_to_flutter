# Autenticación (login)

## Estado actual

| Pieza | Qué hace |
| --- | --- |
| `LoginScreen` (`packages/ui`) | Pantalla de login (solo presentación). Valida el formato del correo. |
| `AuthViewModel` (`apps/crm_app/lib/features/auth`) | Estados `restoring / signedOut / signingIn / signedIn`, bloqueo por intentos, errores. |
| `AuthService` | Puerto de autenticación. Hoy `ApiOficialAuthService`; mañana `EntraAuthService`. |
| `MutableSessionProvider` (`packages/crm_api`) | Sesión viva: `signIn / signOut / refresh / onUnauthorized`. La lee `ApiClient` en **cada** petición. |

Flujo (modo `api`, por defecto, API con `APP_AUTH_ENABLED=false`):

1. El usuario escribe su correo. Se normaliza (trim + minúsculas) y se valida el formato.
2. `GET /dim-oficiales` (todas las páginas) y se busca el correo exacto.
3. Si existe: `Session(userId = correo, carnetOficial, displayName)` y `Authorization: Bearer <API_AUTH_TOKEN>`.
4. Todas las peticiones (GET/POST/PUT/PATCH) llevan `Authorization`; las mutaciones llevan `infoMsg.userId = correo`.
5. Al cerrar sesión (menú del avatar) se destruye el contenedor de la API y las cachés del oficial.

## Seguridad

- El token **no se persiste**. Solo se guarda el correo del último oficial (`shared_preferences`) para restaurar la sesión; al abrir se revalida contra la API.
- Mensaje genérico ante un correo desconocido ("No pudimos iniciar sesión"): no revela qué correos existen.
- Tras 5 rechazos seguidos se bloquea el formulario 30 s. Es un freno de UX; la protección real es del servidor.
- `Session.toString()` nunca imprime el token.
- Un `401` fuerza `refresh(force: true)` y un único reintento; si persiste, se cierra la sesión y se vuelve al login con aviso.
- En builds **release** no hay token por defecto (`API_AUTH_TOKEN` es obligatorio), se ignora la sesión de desarrollo (`API_USER_ID`/`API_CARNET`) y no se pinta el badge DEBUG con el carnet.
- Sin secretos de Azure en el código: solo configuración pública por `--dart-define`.

## Variables (`--dart-define`)

| Variable | Uso |
| --- | --- |
| `API_BASE` | URL de la API (`/sistematica` en Vercel). |
| `API_AUTH_TOKEN` | Valor completo de `Authorization` (`Bearer ...`). Default `Bearer local` solo fuera de release. |
| `API_USER_ID`, `API_CARNET` | Sesión fija de **desarrollo** (omite el login; ignorada en release). |
| `AUTH_MODE` | `api` (default) o `entra`. |
| `ENTRA_TENANT_ID`, `ENTRA_CLIENT_ID`, `ENTRA_API_SCOPE`, `ENTRA_REDIRECT_URI` | Datos públicos de la SPA en Entra ID. |

## Entra ID (pendiente)

Falta recibir: Tenant ID, Client ID de la SPA, audience/scope de la API y un correo de prueba de `DIM_OFICIAL`.
Lo que ya está listo para enchufarlo:

- `EntraAuthService` (hoy devuelve "aún no configurado"): `signIn` = MSAL `loginPopup/Redirect` con `ENTRA_API_SCOPE`; `userId` = claim `preferred_username` (lower/trim).
- `MutableSessionProvider(tokenRefresher: ...)`: el refresher llama `acquireTokenSilent` (interactivo si falla) y devuelve `Bearer <jwt>`; `ApiClient` lo invoca antes de cada petición.
- Con `APP_AUTH_ENABLED=true`, la API valida iss/aud/firma/exp y que `infoMsg.userId` == claim; sin token responde 401 (la app vuelve al login).
- Redirect URI registrada en Azure: `http://localhost:4200` → `flutter run -d chrome --web-port 4200` (abrir siempre como `localhost`, no `127.0.0.1`). Para Vercel hay que registrar su URL como redirect adicional.
- Windows desktop necesitaría otro flujo (PKCE con redirect loopback) y su propio registro.

## Probar localmente

```
flutter run -d chrome --web-port 4200 \
  --dart-define=API_BASE=http://127.0.0.1:8091
# correo de prueba: ana.torres@example.com
```