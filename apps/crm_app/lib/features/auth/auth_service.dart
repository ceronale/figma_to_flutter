import 'package:crm_api/crm_api.dart';

import 'msal_client.dart';
import 'session_storage.dart';

/// Directorio de oficiales (contrato; en producción `dim-oficiales`).
abstract interface class OficialDirectory {
  /// `Ok(null)` si el correo no pertenece a ningún oficial.
  Future<Result<OficialDto?>> findByCorreo(String correo);
}

class CatalogOficialDirectory implements OficialDirectory {
  CatalogOficialDirectory(this._catalog);

  final CatalogRepository _catalog;

  @override
  Future<Result<OficialDto?>> findByCorreo(String correo) =>
      _catalog.findOficialByCorreo(correo);
}

/// Marca interna: el correo no está autorizado (RN-076). La UI muestra un
/// mensaje genérico, sin revelar si el correo existe.
const kEmailNotAuthorized = BusinessFailure('EMAIL_NOT_AUTHORIZED', code: 422);

bool isEmailNotAuthorized(Object? error) =>
    error is BusinessFailure && error.message == kEmailNotAuthorized.message;

/// Marca interna: se está redirigiendo al proveedor de identidad (la página
/// se descarga); no es un error y no debe mostrarse.
const kAuthRedirecting = BusinessFailure('AUTH_REDIRECTING', code: 302);

bool isAuthRedirecting(Object? error) =>
    error is BusinessFailure && error.message == kAuthRedirecting.message;

/// Puerto de autenticación. Hoy: API de oficiales; mañana: Entra ID.
abstract interface class AuthService {
  /// Valida al usuario y devuelve su [Session] (sin tocar el estado global).
  Future<Result<Session>> signIn(String email);

  /// Sesión guardada de la visita anterior, `Ok(null)` si no hay o ya no es
  /// válida. `Err` solo si no se pudo comprobar (p. ej. sin red).
  Future<Result<Session?>> restore();

  /// Cierra la sesión. [localOnly]: solo limpia el estado local (sin
  /// redirigir al proveedor), p. ej. cuando la sesión expiró.
  Future<void> signOut({bool localOnly = false});
}

/// Login por correo validado contra `dim-oficiales` (API con auth apagada).
class ApiOficialAuthService implements AuthService {
  ApiOficialAuthService({
    required OficialDirectory directory,
    required SessionStorage storage,
    required String baseAuthorization,
  })  : _directory = directory,
        _storage = storage,
        _authorization = baseAuthorization;

  final OficialDirectory _directory;
  final SessionStorage _storage;
  final String _authorization;

  @override
  Future<Result<Session>> signIn(String email) async {
    final result = await _lookup(email);
    if (result.isError) return Err(result.errorOrNull!);
    final session = result.valueOrNull;
    if (session == null) return const Err(kEmailNotAuthorized);
    await _storage.writeEmail(session.userId);
    return Ok(session);
  }

  @override
  Future<Result<Session?>> restore() async {
    final saved = await _storage.readEmail();
    if (saved == null) return const Ok(null);
    final result = await _lookup(saved);
    if (result.isError) return Err(result.errorOrNull!);
    final session = result.valueOrNull;
    // El oficial ya no existe: se olvida el correo guardado.
    if (session == null) await _storage.clear();
    return Ok(session);
  }

  @override
  Future<void> signOut({bool localOnly = false}) => _storage.clear();

  Future<Result<Session?>> _lookup(String email) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) return const Ok(null);
    final found = await _directory.findByCorreo(normalized);
    return found.when(
      ok: (o) => o == null
          ? const Ok(null)
          : Ok(
              Session(
                authorization: _authorization,
                // La API compara correo con lower/trim; se envía normalizado.
                userId: o.correo.trim().toLowerCase(),
                carnetOficial: o.carnetOficial,
                displayName: o.nomOficial.isEmpty ? o.correo : o.nomOficial,
              ),
            ),
      err: Err.new,
    );
  }
}

/// Inicio de sesión con Microsoft Entra ID (MSAL, flujo de código + PKCE).
///
/// - `signIn`: redirige a login.microsoftonline.com (la página se descarga).
/// - `restore`: al volver (o al reabrir con sesión en la pestaña) toma la
///   cuenta de MSAL, obtiene el access token de la API y valida que el
///   `preferred_username` sea un oficial registrado.
/// - El `userId` que se envía es ese mismo claim (lower/trim), que es lo que
///   la API compara con `infoMsg.userId` cuando `APP_AUTH_ENABLED=true`.
class EntraAuthService implements AuthService {
  EntraAuthService({
    required MsalClient msal,
    required OficialDirectory directory,
    required MutableSessionProvider session,
  })  : _msal = msal,
        _directory = directory,
        _session = session;

  final MsalClient _msal;
  final OficialDirectory _directory;
  final MutableSessionProvider _session;

  static const _redirectFailed = BusinessFailure(
    'No se pudo abrir el inicio de sesión de Microsoft. Inténtalo de nuevo.',
    code: 502,
  );
  static const _completeFailed = BusinessFailure(
    'No se pudo completar el inicio de sesión con Microsoft. Inténtalo de nuevo.',
    code: 502,
  );

  /// Evita mapear fallos de MSAL a "Sesión no válida" (código 401).
  static BusinessFailure _msalFailed(Object error) {
    final raw = error.toString();
    // MSAL suele incluir "invalid_client", "AADSTS…", etc.
    final detail = raw.length > 240 ? '${raw.substring(0, 240)}…' : raw;
    return BusinessFailure(
      'Microsoft rechazó el inicio de sesión: $detail',
      code: 502,
    );
  }

  /// `Bearer <jwt>` vigente (renueva en silencio) o `null`. Es el
  /// `TokenRefresher` de la sesión.
  Future<String?> bearer({bool force = false}) async {
    try {
      final token = await _msal.acquireToken(force: force);
      return (token == null || token.isEmpty) ? null : 'Bearer $token';
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Result<Session>> signIn(String email) async {
    try {
      await _msal.loginRedirect();
      return const Err(kAuthRedirecting);
    } catch (_) {
      return const Err(_redirectFailed);
    }
  }

  @override
  Future<Result<Session?>> restore() async {
    final MsalAccount? account;
    try {
      account = await _msal.initialize();
    } catch (e) {
      return Err(_msalFailed(e));
    }
    if (account == null) return const Ok(null);

    final bearerToken = await bearer();
    if (bearerToken == null) {
      await _msal.logout(localOnly: true);
      return const Ok(null);
    }

    final correo = account.username.trim().toLowerCase();
    // El directorio ya se consulta con el JWT.
    _session.setBaseAuthorization(bearerToken);
    final found = await _directory.findByCorreo(correo);
    if (found.isError) return Err(found.errorOrNull!);
    final oficial = found.valueOrNull;
    if (oficial == null) {
      // Cuenta Microsoft válida pero que no es oficial: se descarta.
      await _msal.logout(localOnly: true);
      _session.setBaseAuthorization('');
      return const Err(kEmailNotAuthorized);
    }
    return Ok(
      Session(
        authorization: bearerToken,
        userId: correo,
        carnetOficial: oficial.carnetOficial,
        displayName: oficial.nomOficial.isEmpty
            ? (account.name.isEmpty ? correo : account.name)
            : oficial.nomOficial,
      ),
    );
  }

  @override
  Future<void> signOut({bool localOnly = false}) async {
    try {
      await _msal.logout(localOnly: localOnly);
    } catch (_) {}
  }
}

/// Login visible pero SIN validación de Microsoft (mientras la URL de
/// producción no esté registrada en Azure): el botón "Inicia sesión" entra
/// como el oficial de demostración, tomado de `dim-oficiales`.
///
/// Para activar Microsoft: usar [EntraAuthService] (`AUTH_MODE=entra`, o
/// cambiar el default en `AuthConfig`) y descomentar la línea marcada abajo.
class DemoAuthService implements AuthService {
  DemoAuthService({
    required OficialDirectory directory,
    required String baseAuthorization,
    required String demoEmail,
  })  : _directory = directory,
        _authorization = baseAuthorization,
        _demoEmail = demoEmail.trim().toLowerCase();

  final OficialDirectory _directory;
  final String _authorization;
  final String _demoEmail;

  @override
  Future<Result<Session>> signIn(String email) async {
    // TODO(azure): validar con Microsoft cuando la URL esté registrada.
    // await _entra.signIn(email); // <- redirige a login.microsoftonline.com

    final found = await _directory.findByCorreo(_demoEmail);
    return found.when(
      ok: (o) => o == null
          ? const Err(kEmailNotAuthorized)
          : Ok(
              Session(
                authorization: _authorization,
                userId: o.correo.trim().toLowerCase(),
                carnetOficial: o.carnetOficial,
                displayName: o.nomOficial.isEmpty ? o.correo : o.nomOficial,
              ),
            ),
      err: Err.new,
    );
  }

  /// Sin persistencia: cada visita pasa por el login (como con Microsoft).
  @override
  Future<Result<Session?>> restore() async => const Ok(null);

  @override
  Future<void> signOut({bool localOnly = false}) async {}
}
