import 'auth_config.dart';
import 'msal_client.dart';

/// Plataformas sin MSAL (Windows/móvil/tests): el login de Microsoft no está
/// disponible todavía.
MsalClient createMsalClient(EntraConfig config) => _UnsupportedMsalClient();

class _UnsupportedMsalClient implements MsalClient {
  @override
  Future<MsalAccount?> initialize() async => null;

  @override
  Future<void> loginRedirect() async => throw UnsupportedError(
        'El inicio de sesión con Microsoft solo está disponible en web.',
      );

  @override
  Future<String?> acquireToken({bool force = false}) async => null;

  @override
  Future<void> logout({bool localOnly = false}) async {}
}
