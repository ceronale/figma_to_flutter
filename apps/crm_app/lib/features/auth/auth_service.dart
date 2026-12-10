import 'package:crm_api/crm_api.dart';

import 'auth_config.dart';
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

/// Puerto de autenticación. Hoy: API de oficiales; mañana: Entra ID.
abstract interface class AuthService {
  /// Valida al usuario y devuelve su [Session] (sin tocar el estado global).
  Future<Result<Session>> signIn(String email);

  /// Sesión guardada de la visita anterior, `Ok(null)` si no hay o ya no es
  /// válida. `Err` solo si no se pudo comprobar (p. ej. sin red).
  Future<Result<Session?>> restore();

  Future<void> signOut();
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
  Future<void> signOut() => _storage.clear();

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

/// Microsoft Entra ID (MSAL). Pendiente: faltan tenant, clientId y scope.
///
/// Contrato previsto cuando se implemente:
/// - `signIn`: `loginPopup`/`loginRedirect` con [EntraConfig.apiScope]; el
///   `userId` es el claim `preferred_username` (lower/trim).
/// - El `TokenRefresher` de `MutableSessionProvider` llama a
///   `acquireTokenSilent` (interactivo si falla) y devuelve `Bearer <jwt>`.
/// - Con `APP_AUTH_ENABLED=true` la API valida iss/aud/firma/exp y que
///   `infoMsg.userId` coincida con el claim.
class EntraAuthService implements AuthService {
  EntraAuthService(this.config);

  final EntraConfig config;

  static const _notReady = BusinessFailure(
    'El inicio de sesión con Microsoft aún no está configurado.',
    code: 501,
  );

  @override
  Future<Result<Session>> signIn(String email) async => const Err(_notReady);

  @override
  Future<Result<Session?>> restore() async => const Ok(null);

  @override
  Future<void> signOut() async {}
}
