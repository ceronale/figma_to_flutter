import 'auth_config.dart';
import 'msal_client_stub.dart'
    if (dart.library.js_interop) 'msal_client_web.dart' as impl;

/// Cuenta de Microsoft con sesión iniciada.
class MsalAccount {
  const MsalAccount({required this.username, this.name = ''});

  /// `preferred_username` (correo corporativo).
  final String username;
  final String name;
}

/// Puerto hacia MSAL (Microsoft Authentication Library).
///
/// En web lo implementa `msal-browser` por interop JS; en tests, un fake.
abstract interface class MsalClient {
  /// Inicializa MSAL y procesa la respuesta de una redirección pendiente
  /// (al volver de login.microsoftonline.com). Devuelve la cuenta activa, o
  /// `null` si nadie inició sesión. Lanza si la redirección terminó en error.
  Future<MsalAccount?> initialize();

  /// Redirige a Microsoft para iniciar sesión (la página se descarga).
  Future<void> loginRedirect();

  /// Access token de la API (`null` si ya no se puede obtener en silencio).
  Future<String?> acquireToken({bool force = false});

  /// Cierra la sesión. [localOnly] solo borra la caché local (sin redirigir
  /// a Microsoft), p. ej. cuando el token expiró.
  Future<void> logout({bool localOnly = false});
}

MsalClient createMsalClient(EntraConfig config) =>
    impl.createMsalClient(config);
