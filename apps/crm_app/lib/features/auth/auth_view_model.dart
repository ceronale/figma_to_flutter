import 'dart:async';

import 'package:crm_api/crm_api.dart';
import 'package:flutter/foundation.dart';
import 'package:ui/ui.dart';

import '../../core/feedback/api_error_presenter.dart';
import 'auth_service.dart';

enum AuthStatus { restoring, signedOut, signingIn, signedIn }

/// Estado y comandos del login (MVVM).
class AuthViewModel extends ChangeNotifier {
  AuthViewModel({
    required AuthService service,
    required MutableSessionProvider session,
    Session? devSession,
    this.requiresEmail = true,
    this.maxAttempts = 5,
    this.lockDuration = const Duration(seconds: 30),
    this.requestTimeout = const Duration(seconds: 30),
  })  : _service = service,
        _session = session,
        _devSession = devSession {
    _session.addListener(_onSessionChanged);
  }

  final AuthService _service;
  final MutableSessionProvider _session;
  final Session? _devSession;

  /// `false` con Microsoft: la identidad la da el proveedor, no un campo.
  final bool requiresEmail;

  /// Fallos seguidos que activan el bloqueo temporal (freno de UX; la
  /// protección real contra fuerza bruta es del servidor).
  final int maxAttempts;
  final Duration lockDuration;
  final Duration requestTimeout;

  AuthStatus _status = AuthStatus.restoring;
  String? _errorTitle;
  String? _errorMessage;
  int _failures = 0;
  int _lockedSeconds = 0;
  Timer? _lockTimer;
  bool _disposed = false;

  AuthStatus get status => _status;
  String? get errorTitle => _errorTitle;
  String? get errorMessage => _errorMessage;
  int get lockedSeconds => _lockedSeconds;
  bool get isLocked => _lockedSeconds > 0;

  /// Oficial con sesión activa (vacía si no hay).
  Session get user => _session.current;

  static const deniedTitle = 'No pudimos iniciar sesión';
  static const deniedMessage =
      'Revisa tu correo corporativo. Si el problema continúa, contacta a soporte.';

  Future<void> restore() async {
    _status = AuthStatus.restoring;
    notifyListeners();

    final dev = _devSession;
    if (dev != null) {
      _session.signIn(dev);
      _status = AuthStatus.signedIn;
      notifyListeners();
      return;
    }

    final result = await _guard(_service.restore());
    if (_disposed) return;
    result.when(
      ok: (session) {
        if (session == null) {
          _status = AuthStatus.signedOut;
        } else {
          _session.signIn(session);
          _status = AuthStatus.signedIn;
        }
      },
      err: (e) {
        // No se pudo comprobar la sesión guardada: se pide entrar de nuevo
        // (el correo guardado se conserva para el siguiente intento).
        _status = AuthStatus.signedOut;
        _setError(e);
      },
    );
    notifyListeners();
  }

  Future<void> signIn(String email) async {
    if (_status == AuthStatus.signingIn || isLocked) return;
    final invalid = requiresEmail
        ? AppInput.validate(AppInputKind.email, email, required: true)
        : null;
    if (invalid != null) {
      _status = AuthStatus.signedOut;
      _errorTitle = deniedTitle;
      _errorMessage = invalid;
      notifyListeners();
      return;
    }

    _status = AuthStatus.signingIn;
    _errorTitle = null;
    _errorMessage = null;
    notifyListeners();

    final result = await _guard(_service.signIn(email.trim().toLowerCase()));
    if (_disposed) return;
    result.when(
      ok: (session) {
        _failures = 0;
        _session.signIn(session);
        _status = AuthStatus.signedIn;
      },
      err: (e) {
        if (isAuthRedirecting(e)) return; // la página va a Microsoft
        _status = AuthStatus.signedOut;
        _setError(e);
        // Solo cuenta como intento fallido lo que el servidor rechazó.
        if (isEmailNotAuthorized(e)) _registerFailure();
      },
    );
    notifyListeners();
  }

  Future<void> signOut() async {
    _status = AuthStatus.signedOut; // antes de la sesión: no es "expiró"
    _errorTitle = null;
    _errorMessage = null;
    _session.signOut();
    notifyListeners();
    // Puede redirigir a Microsoft para cerrar su sesión: va al final.
    await _service.signOut();
  }

  void dismissError() {
    if (_errorMessage == null) return;
    _errorTitle = null;
    _errorMessage = null;
    notifyListeners();
  }

  /// La API devolvió 401 y no se pudo renovar: volver al login.
  void _onSessionChanged() {
    if (_status == AuthStatus.signedIn && !_session.isSignedIn) {
      _status = AuthStatus.signedOut;
      _errorTitle = 'Sesión expirada';
      _errorMessage =
          _session.expiredReason ?? 'Inicia sesión de nuevo para continuar.';
      unawaited(_service.signOut(localOnly: true));
      notifyListeners();
    }
  }

  void _registerFailure() {
    _failures++;
    if (_failures < maxAttempts) return;
    _failures = 0;
    _lockedSeconds = lockDuration.inSeconds;
    _lockTimer?.cancel();
    _lockTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      _lockedSeconds--;
      if (_lockedSeconds <= 0) {
        _lockedSeconds = 0;
        t.cancel();
      }
      if (!_disposed) notifyListeners();
    });
  }

  void _setError(Object? e) {
    if (isEmailNotAuthorized(e)) {
      _errorTitle = deniedTitle;
      _errorMessage = deniedMessage;
      return;
    }
    final m = ApiErrorPresenter.present(
      e,
      fallback: 'No se pudo iniciar sesión. Inténtalo de nuevo.',
    );
    _errorTitle = m.title;
    _errorMessage = m.message;
  }

  /// Aplica el tope de espera y convierte excepciones en `Err`.
  Future<Result<T>> _guard<T>(Future<Result<T>> call) async {
    try {
      return await call.timeout(requestTimeout);
    } on TimeoutException {
      return const Err(NetworkFailure('Timeout al contactar la API'));
    } catch (e) {
      return Err(DecodeFailure(e.toString()));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _lockTimer?.cancel();
    _session.removeListener(_onSessionChanged);
    super.dispose();
  }
}
