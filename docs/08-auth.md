# Autenticación (login)

## Estado actual

Por defecto el login es **Microsoft Entra ID** (redirect a `login.microsoftonline.com`, sin campo de correo). El modo `api` (correo contra `GET /dim-oficiales`) queda solo para desarrollo.

| Pieza | Qué hace |
| --- | --- |
| `LoginScreen` (`packages/ui`) | Presentación. `microsoft: true` = un solo botón; si no, campo de correo con validación. |
| `AuthViewModel` (`apps/crm_app/lib/features/auth`) | Estados `restoring / signedOut / signingIn / signedIn`, bloqueo por intentos, errores. |
| `AuthService` | Puerto. `EntraAuthService` (MSAL) o `ApiOficialAuthService` (dev). |
| `MsalClient` | Interop con `msal-browser` 3.30.0 (vendorizado en `web/` con SRI). En plataformas sin web es un stub. |
| `MutableSessionProvider` (`packages/crm_api`) | Sesión viva: `signIn / signOut / refresh / onUnauthorized`. La lee `ApiClient` en **cada** petición. |

## Flujo Microsoft

1. Botón "Iniciar sesión con Microsoft" → `loginRedirect` con scope `ENTRA_API_SCOPE` (`prompt=select_account`).
2. Al volver, `index.html` captura `#code=`/`#error=` antes de que arranque Flutter (el router por hash lo rompería), limpia la URL y MSAL lo procesa (`handleRedirectPromise`).
3. `userId` = claim `preferred_username` (trim + minúsculas). Se busca el oficial en `GET /dim-oficiales`; si no existe, se cierra la sesión local y se muestra el mensaje genérico.
4. Todas las peticiones llevan `Authorization: Bearer <jwt>`; las mutaciones llevan `infoMsg.userId = correo`. `ApiClient` pide el token a MSAL (`acquireTokenSilent`) en cada intento.
5. `401` → refresh forzado + un reintento; si persiste, vuelve al login con aviso.
6. Cerrar sesión: limpia la sesión local y la caché de MSAL (sin pasar por el logout de Microsoft).

## Seguridad

- El token **no se persiste** en la app. MSAL usa `sessionStorage` (se pierde al cerrar la pestaña).
- Sin secretos de Azure en el código: solo IDs públicos de la SPA (PKCE, sin client secret).
- Mensaje genérico ante un usuario no autorizado ("No pudimos iniciar sesión").
- `Session.toString()` nunca imprime el token.
- Builds **release**: sin `Bearer local` por defecto, se ignora la sesión de desarrollo (`API_USER_ID`/`API_CARNET`) y no se pinta el badge DEBUG.

## Variables (`--dart-define`)

| Variable | Uso |
| --- | --- |
| `API_BASE` | URL de la API (`/sistematica` en Vercel). |
| `AUTH_MODE` | `entra` (default), `api` (dev: login por correo) u `off` (sin login: entra como `API_USER_ID`/`API_CARNET`, default ana.torres / OF-10421, sin "Cerrar sesión"; solo con la API en `APP_AUTH_ENABLED=false`). |
| `ENTRA_TENANT_ID` | Default `0a4d4c81-3291-4ca2-bb8b-b84fe254f1a8`. |
| `ENTRA_CLIENT_ID` | Default `6cc1dd7b-ceba-4d13-897f-da88396cf720`. |
| `ENTRA_API_SCOPE` | Default `api://6cc1dd7b-ceba-4d13-897f-da88396cf720/access_as_user`. |
| `ENTRA_REDIRECT_URI` | Default: origen actual en web (`Uri.base.origin`), `http://localhost:4200` fuera de web. |
| `API_AUTH_TOKEN`, `API_USER_ID`, `API_CARNET` | Solo modo `api` / desarrollo. |

## Azure: redirect URIs

La redirect URI debe estar registrada como **SPA** en la app de Azure y coincidir exactamente con el origen:

- `http://localhost:4200` (ya registrada). Abrir siempre como `localhost`, no `127.0.0.1`.
- Producción (Vercel): registrar su URL (p. ej. `https://web-two-omega-jawa7hhr1m.vercel.app`); si no, Microsoft responde `AADSTS50011`.
- La API debe permitir CORS desde esos orígenes (aquí `/sistematica` va por rewrite de Vercel, mismo origen).

Windows desktop no tiene login Microsoft todavía (haría falta PKCE con loopback y su propio registro).

## Probar localmente

```
flutter run -d chrome --web-port 4200 --dart-define=API_BASE=http://localhost:4200/sistematica
# Dev sin Microsoft:
flutter run -d chrome --dart-define=AUTH_MODE=api --dart-define=API_BASE=http://127.0.0.1:8091
# correo de prueba: ana.torres@example.com
```

## Deploy web (Vercel)

`flutter build web --release --dart-define=API_BASE=/sistematica` (+ `--dart-define=AUTH_MODE=off` mientras el login esté apagado; quitarlo para reactivar Microsoft) y desplegar `build/web` con el rewrite `/sistematica/:path*` → API.
