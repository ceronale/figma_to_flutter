/// Quién opera la app: credencial + oficial (correo y carnet).
///
/// Es lo único que cambia entre usuarios. Los servicios nunca guardan estos
/// valores: los piden a un [SessionProvider] en cada petición, así que un
/// login real solo tiene que entregar otro proveedor.
class Session {
  const Session({
    required this.authorization,
    required this.userId,
    required this.carnetOficial,
  });

  /// Valor completo de la cabecera `Authorization` (p. ej. `Bearer xyz`).
  final String authorization;

  /// Correo del oficial (`correo` en query, `userId` en `infoMsg`).
  final String userId;

  final String carnetOficial;

  bool get hasAuth => authorization.trim().isNotEmpty;
  bool get hasActor =>
      userId.trim().isNotEmpty && carnetOficial.trim().isNotEmpty;

  /// `?correo=` (consultas por oficial).
  Map<String, String> get correoQuery => {
        if (userId.trim().isNotEmpty) 'correo': userId.trim(),
      };

  /// `?correo=&carnetOficial=` (consultas que filtran cartera).
  Map<String, String> get actorQuery => {
        ...correoQuery,
        if (carnetOficial.trim().isNotEmpty)
          'carnetOficial': carnetOficial.trim(),
      };
}

/// Fuente de la sesión vigente. Se lee en cada petición.
abstract interface class SessionProvider {
  Session get current;
}

/// Sesión fija (tests o integraciones sin login).
class StaticSessionProvider implements SessionProvider {
  const StaticSessionProvider(this.current);

  @override
  final Session current;
}

/// Sesión tomada de `--dart-define` al compilar.
///
/// Mientras no exista un endpoint de login, la app opera con esta sesión.
/// Si no se definen los valores se usa [demo] (usuario de pruebas): es el
/// ÚNICO lugar con credenciales por defecto. Cuando haya login, bastará con
/// pasar otro [SessionProvider] a `CrmApiContainer`.
///
/// ```
/// flutter run -d chrome \
///   --dart-define=API_AUTH_TOKEN=Bearer xyz \
///   --dart-define=API_USER_ID=oficial@banco.com \
///   --dart-define=API_CARNET=OF-1
/// ```
class ConfigSessionProvider implements SessionProvider {
  ConfigSessionProvider() : current = _fromEnvironment();

  /// Sesión de pruebas (API local / demo).
  static const demo = Session(
    authorization: 'Bearer local',
    userId: 'ana.torres@example.com',
    carnetOficial: 'OF-10421',
  );

  @override
  final Session current;

  static Session _fromEnvironment() {
    const token = String.fromEnvironment('API_AUTH_TOKEN');
    const user = String.fromEnvironment('API_USER_ID');
    const carnet = String.fromEnvironment('API_CARNET');
    return Session(
      authorization: token.isNotEmpty ? token : demo.authorization,
      userId: user.isNotEmpty ? user : demo.userId,
      carnetOficial: carnet.isNotEmpty ? carnet : demo.carnetOficial,
    );
  }
}
