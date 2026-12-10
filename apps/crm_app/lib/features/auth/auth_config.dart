import 'package:crm_api/crm_api.dart';
import 'package:flutter/foundation.dart';

/// Configuración pública del login (solo `--dart-define`; sin secretos).
abstract final class AuthConfig {
  /// `api` (por defecto): valida el correo contra `dim-oficiales`.
  /// `entra`: Microsoft Entra ID (pendiente de datos de Azure).
  static const mode = String.fromEnvironment('AUTH_MODE', defaultValue: 'api');

  /// Credencial que se envía como `Authorization` (la API con auth apagada la
  /// ignora; con `APP_AUTH_ENABLED=true` será el JWT de Entra).
  ///
  /// En release NO hay valor por defecto: hay que definir `API_AUTH_TOKEN`.
  static String get baseAuthorization {
    const token = String.fromEnvironment('API_AUTH_TOKEN');
    if (token.isNotEmpty) return token;
    return kReleaseMode ? '' : 'Bearer local';
  }

  /// Sesión fija de desarrollo (`API_USER_ID` + `API_CARNET`): omite el login.
  /// Se ignora en release para que ningún build público arranque "logueado".
  static Session? get devSession {
    if (kReleaseMode) return null;
    const user = String.fromEnvironment('API_USER_ID');
    const carnet = String.fromEnvironment('API_CARNET');
    if (user.isEmpty || carnet.isEmpty) return null;
    return Session(
      authorization: baseAuthorization,
      userId: user,
      carnetOficial: carnet,
      displayName: user,
    );
  }
}

/// Datos públicos de la app SPA registrada en Entra ID (cuando existan).
class EntraConfig {
  const EntraConfig({
    required this.tenantId,
    required this.clientId,
    required this.apiScope,
    required this.redirectUri,
  });

  factory EntraConfig.fromEnvironment() => const EntraConfig(
        tenantId: String.fromEnvironment('ENTRA_TENANT_ID'),
        clientId: String.fromEnvironment('ENTRA_CLIENT_ID'),
        apiScope: String.fromEnvironment('ENTRA_API_SCOPE'),
        redirectUri: String.fromEnvironment(
          'ENTRA_REDIRECT_URI',
          defaultValue: 'http://localhost:4200',
        ),
      );

  final String tenantId;
  final String clientId;

  /// Scope de la API, p. ej. `api://<app-id>/access_as_user`.
  final String apiScope;
  final String redirectUri;

  String get authority => 'https://login.microsoftonline.com/$tenantId';

  bool get isComplete =>
      tenantId.isNotEmpty && clientId.isNotEmpty && apiScope.isNotEmpty;
}
