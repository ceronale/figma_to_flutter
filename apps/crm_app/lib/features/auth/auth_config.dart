import 'package:crm_api/crm_api.dart';
import 'package:flutter/foundation.dart';

/// Configuración pública del login (solo `--dart-define`; sin secretos).
abstract final class AuthConfig {
  /// - `demo` (por defecto): muestra el login (botón "Inicia sesión") pero NO
  ///   valida con Microsoft; entra como el oficial de demostración. Mientras
  ///   la URL de producción no esté registrada en Azure.
  /// - `entra`: login real con Microsoft Entra ID (redirect + Bearer JWT).
  /// - `api`: solo desarrollo; valida el correo contra `dim-oficiales`.
  /// - `off`: sin pantalla de login (entra directo como el oficial demo).
  static const mode = String.fromEnvironment('AUTH_MODE', defaultValue: 'demo');

  static bool get isOff => mode == 'off';

  static bool get isDemo => mode == 'demo';

  static bool get usesMicrosoft => mode == 'entra';

  /// El login muestra solo el botón (sin campo de correo).
  static bool get showsMicrosoftLogin => usesMicrosoft || isDemo;

  /// Oficial con el que entran los modos `demo` y `off`.
  static const demoUser = String.fromEnvironment(
    'API_USER_ID',
    defaultValue: 'ana.torres@example.com',
  );
  static const _offCarnet =
      String.fromEnvironment('API_CARNET', defaultValue: 'OF-10421');

  /// Credencial que se envía como `Authorization` antes de tener un JWT (la
  /// API con auth apagada la ignora). Con Microsoft no hay valor previo: el
  /// `Bearer <jwt>` llega después del login.
  ///
  /// En release NO hay valor por defecto: hay que definir `API_AUTH_TOKEN`.
  static String get baseAuthorization {
    if (usesMicrosoft) return '';
    const token = String.fromEnvironment('API_AUTH_TOKEN');
    if (token.isNotEmpty) return token;
    return (kReleaseMode && !isOff && !isDemo) ? '' : 'Bearer local';
  }

  /// Sesión fija de desarrollo (`API_USER_ID` + `API_CARNET`): omite el login.
  /// Se ignora en release para que ningún build público arranque "logueado".
  static Session? get devSession {
    if (isOff) {
      const token = String.fromEnvironment('API_AUTH_TOKEN');
      return Session(
        authorization: token.isNotEmpty ? token : 'Bearer local',
        userId: demoUser,
        carnetOficial: _offCarnet,
        displayName: demoUser,
      );
    }
    if (kReleaseMode) return null;
    const user = String.fromEnvironment('API_USER_ID');
    const carnet = String.fromEnvironment('API_CARNET');
    if (user.isEmpty || carnet.isEmpty) return null;
    const token = String.fromEnvironment('API_AUTH_TOKEN');
    return Session(
      authorization: token.isNotEmpty ? token : 'Bearer local',
      userId: user,
      carnetOficial: carnet,
      displayName: user,
    );
  }
}

/// Datos públicos de la app SPA registrada en Entra ID (no son secretos).
class EntraConfig {
  const EntraConfig({
    required this.tenantId,
    required this.clientId,
    required this.apiScope,
    required this.redirectUri,
  });

  static const defaultTenantId = '0a4d4c81-3291-4ca2-bb8b-b84fe254f1a8';
  static const defaultClientId = '6cc1dd7b-ceba-4d13-897f-da88396cf720';
  /// Scope reservado de Azure (con punto): `api://<appId>/.default`.
  static const defaultApiScope =
      'api://6cc1dd7b-ceba-4d13-897f-da88396cf720/.default';

  /// Los valores por defecto son los del registro de la app; se pueden
  /// sobrescribir por `--dart-define`. El redirect por defecto es el origen
  /// desde el que se sirve la app (en local: `http://localhost:4200`) y debe
  /// estar registrado en Azure como "Single-page application".
  factory EntraConfig.fromEnvironment() {
    const tenant = String.fromEnvironment('ENTRA_TENANT_ID');
    const client = String.fromEnvironment('ENTRA_CLIENT_ID');
    const scope = String.fromEnvironment('ENTRA_API_SCOPE');
    const redirect = String.fromEnvironment('ENTRA_REDIRECT_URI');
    return EntraConfig(
      tenantId: tenant.isNotEmpty ? tenant : defaultTenantId,
      clientId: client.isNotEmpty ? client : defaultClientId,
      apiScope: scope.isNotEmpty ? scope : defaultApiScope,
      redirectUri: redirect.isNotEmpty
          ? redirect
          : (kIsWeb ? Uri.base.origin : 'http://localhost:4200'),
    );
  }

  final String tenantId;
  final String clientId;

  /// Scope de la API, p. ej. `api://<app-id>/.default`.
  final String apiScope;
  final String redirectUri;

  String get authority => 'https://login.microsoftonline.com/$tenantId';

  bool get isComplete =>
      tenantId.isNotEmpty && clientId.isNotEmpty && apiScope.isNotEmpty;
}
