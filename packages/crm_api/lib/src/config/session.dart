import 'package:flutter/foundation.dart';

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
    this.displayName = '',
  });

  /// Sin credencial ni oficial (antes de iniciar sesión).
  static const empty =
      Session(authorization: '', userId: '', carnetOficial: '');

  /// Valor completo de la cabecera `Authorization` (p. ej. `Bearer xyz`).
  final String authorization;

  /// Correo del oficial (`correo` en query, `userId` en `infoMsg`).
  final String userId;

  final String carnetOficial;

  /// Nombre del oficial (solo para mostrar en la UI).
  final String displayName;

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

  Session copyWith({String? authorization}) => Session(
        authorization: authorization ?? this.authorization,
        userId: userId,
        carnetOficial: carnetOficial,
        displayName: displayName,
      );

  /// Nunca imprime la credencial (logs / errores / depurador).
  @override
  String toString() =>
      'Session(userId: $userId, carnet: $carnetOficial, auth: ${hasAuth ? '***' : '-'})';
}

/// Fuente de la sesión vigente. Se lee en cada petición.
abstract interface class SessionProvider {
  Session get current;
}

/// Sesión que puede renovar su credencial y reaccionar a un 401.
///
/// [ApiClient] llama [refresh] antes de cada petición y, ante un 401, fuerza
/// una renovación y reintenta una vez; si sigue fallando avisa con
/// [onUnauthorized] (la app vuelve al login).
abstract interface class RefreshableSession implements SessionProvider {
  Future<void> refresh({bool force = false});

  void onUnauthorized();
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

/// Entrega la credencial vigente (`Bearer <jwt>`) o `null` si ya no hay.
///
/// Con Entra ID será cquireTokenSilent; con [force] ignora cualquier caché.
typedef TokenRefresher = Future<String?> Function({bool force});

/// Sesión de la app con login/logout (reemplaza la sesión fija de compilación).
///
/// Mientras nadie inicia sesión conserva solo la credencial base (para poder
/// consultar el directorio de oficiales al hacer login) y ningún oficial. Al
/// cerrar sesión se borra todo el rastro del usuario anterior.
class MutableSessionProvider extends ChangeNotifier
    implements RefreshableSession {
  MutableSessionProvider({
    String baseAuthorization = '',
    TokenRefresher? tokenRefresher,
  })  : _initialBase = baseAuthorization,
        _base = baseAuthorization,
        _refresher = tokenRefresher,
        _current = Session(
          authorization: baseAuthorization,
          userId: '',
          carnetOficial: '',
        );

  final String _initialBase;
  String _base;
  final TokenRefresher? _refresher;
  Session _current;
  String? _expiredReason;
  Future<void>? _inflight;
  bool _inflightForce = false;

  @override
  Session get current => _current;

  bool get isSignedIn => _current.hasActor;

  /// Motivo si la sesión terminó sola (401); la pantalla de login lo muestra.
  String? get expiredReason => _expiredReason;

  /// Credencial para las consultas previas al login (p. ej. el JWT recién
  /// obtenido, para validar al oficial en el directorio). Se descarta al
  /// cerrar sesión.
  void setBaseAuthorization(String authorization) {
    _base = authorization;
    if (!isSignedIn) {
      _current = Session(authorization: _base, userId: '', carnetOficial: '');
    }
  }

  void signIn(Session session) {
    _expiredReason = null;
    _current =
        session.hasAuth ? session : session.copyWith(authorization: _base);
    notifyListeners();
  }

  void signOut({String? reason}) {
    _expiredReason = reason;
    _base = _initialBase;
    _current = Session(authorization: _base, userId: '', carnetOficial: '');
    notifyListeners();
  }

  @override
  Future<void> refresh({bool force = false}) {
    final refresher = _refresher;
    if (refresher == null || !isSignedIn) return Future<void>.value();
    // Una sola renovación en vuelo: las demás peticiones esperan la misma
    // (antes retornaban al instante y reintentaban con el token viejo).
    final running = _inflight;
    if (running != null) {
      if (!force || _inflightForce) return running;
      // Pidieron forzar y lo que corre no lo era: tras terminar, se fuerza.
      return running.then((_) => refresh(force: true));
    }
    _inflightForce = force;
    final f = _doRefresh(refresher, force).whenComplete(() {
      _inflight = null;
    });
    _inflight = f;
    return f;
  }

  Future<void> _doRefresh(TokenRefresher refresher, bool force) async {
    try {
      final token = await refresher(force: force);
      if (!isSignedIn) return; // cerró sesión mientras se renovaba
      if (token == null || token.trim().isEmpty) {
        onUnauthorized();
        return;
      }
      if (token != _current.authorization) {
        _current = _current.copyWith(authorization: token);
      }
    } catch (_) {
      // Sin red al renovar: se deja la credencial actual; la API decidirá.
    }
  }

  @override
  void onUnauthorized() {
    if (!isSignedIn) return;
    signOut(reason: 'Tu sesión expiró. Inicia sesión de nuevo.');
  }
}
