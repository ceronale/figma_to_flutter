import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'auth_config.dart';
import 'msal_client.dart';

MsalClient createMsalClient(EntraConfig config) => _WebMsalClient(config);

@JS('msal.PublicClientApplication')
extension type _Pca._(JSObject _) implements JSObject {
  external _Pca(JSObject config);

  external JSPromise<JSAny?> initialize();

  @JS('handleRedirectPromise')
  external JSPromise<JSAny?> handleRedirect([JSString? hash]);

  external JSArray<JSObject> getAllAccounts();

  external void setActiveAccount(JSObject? account);

  external JSObject? getActiveAccount();

  external JSPromise<JSAny?> loginRedirect(JSObject request);

  external JSPromise<JSObject> acquireTokenSilent(JSObject request);

  external JSPromise<JSAny?> logoutRedirect(JSObject request);
}

/// `msal-browser` (cargado desde `web/index.html` con SRI) vía interop.
class _WebMsalClient implements MsalClient {
  _WebMsalClient(this._config);

  final EntraConfig _config;
  _Pca? _pca;

  List<JSString> get _scopes => [_config.apiScope.toJS];

  Future<_Pca> _instance() async {
    final existing = _pca;
    if (existing != null) return existing;
    final cfg = {
      'auth': {
        'clientId': _config.clientId,
        'authority': _config.authority,
        'redirectUri': _config.redirectUri,
        'postLogoutRedirectUri': _config.redirectUri,
        // La app decide a dónde queda el usuario; no navegar de vuelta.
        'navigateToLoginRequestUrl': false,
      },
      // sessionStorage: el token no sobrevive al cerrar la pestaña.
      'cache': {'cacheLocation': 'sessionStorage'},
    }.jsify()! as JSObject;
    final pca = _Pca(cfg);
    await pca.initialize().toDart;
    return _pca = pca;
  }

  static String _str(JSObject o, String key) {
    final v = o.getProperty<JSAny?>(key.toJS);
    return v.isA<JSString>() ? (v as JSString).toDart : '';
  }

  /// Extrae `errorCode` / `errorMessage` / `subError` del AuthError de MSAL.
  static String _jsAuthError(Object e) {
    if (e is JSAny && e.isA<JSObject>()) {
      final o = e as JSObject;
      final code = _str(o, 'errorCode');
      final msg = _str(o, 'errorMessage');
      final sub = _str(o, 'subError');
      final parts = <String>[
        if (code.isNotEmpty) code,
        if (msg.isNotEmpty) msg,
        if (sub.isNotEmpty) sub,
      ];
      if (parts.isNotEmpty) return parts.join(' — ');
    }
    return e.toString();
  }

  MsalAccount _toAccount(JSObject a) =>
      MsalAccount(username: _str(a, 'username'), name: _str(a, 'name'));

  @override
  Future<MsalAccount?> initialize() async {
    final pca = await _instance();

    // La redirección se capturó en index.html (y se limpió la URL).
    final raw = globalContext.getProperty<JSAny?>('__msalRedirectHash'.toJS);
    final hash = raw.isA<JSString>() ? raw as JSString : null;
    globalContext.setProperty('__msalRedirectHash'.toJS, null);

    try {
      final result =
          await (hash == null ? pca.handleRedirect() : pca.handleRedirect(hash))
              .toDart;
      if (result.isA<JSObject>()) {
        final account =
            (result as JSObject).getProperty<JSAny?>('account'.toJS);
        if (account.isA<JSObject>()) pca.setActiveAccount(account as JSObject);
      }
    } catch (e) {
      // Propagar código/detalle de MSAL (invalid_client, AADSTS…), no un genérico.
      throw StateError(_jsAuthError(e));
    }

    final active = pca.getActiveAccount();
    if (active != null) return _toAccount(active);
    final all = pca.getAllAccounts().toDart;
    if (all.isEmpty) return null;
    pca.setActiveAccount(all.first);
    return _toAccount(all.first);
  }

  @override
  Future<void> loginRedirect() async {
    final pca = await _instance();
    final request = {
      'scopes': _config.apiScope.isEmpty ? <String>[] : [_config.apiScope],
      'prompt': 'select_account',
    }.jsify()! as JSObject;
    await pca.loginRedirect(request).toDart;
  }

  @override
  Future<String?> acquireToken({bool force = false}) async {
    try {
      final pca = await _instance();
      final account = pca.getActiveAccount();
      if (account == null) return null;
      final request = JSObject()
        ..setProperty('scopes'.toJS, _scopes.toJS)
        ..setProperty('account'.toJS, account)
        ..setProperty('forceRefresh'.toJS, force.toJS);
      final result = await pca.acquireTokenSilent(request).toDart;
      final token = _str(result, 'accessToken');
      return token.isEmpty ? null : token;
    } catch (_) {
      // Requiere interacción (token vencido, consentimiento) o sin red: el
      // llamador decide; nunca se abre una redirección por sorpresa.
      return null;
    }
  }

  @override
  Future<void> logout({bool localOnly = false}) async {
    final pca = await _instance();
    final account = pca.getActiveAccount();
    final request = JSObject();
    if (account != null) request.setProperty('account'.toJS, account);
    if (localOnly) {
      // `false` evita la navegación: solo se limpia la caché local.
      request.setProperty(
        'onRedirectNavigate'.toJS,
        ((JSAny? _) => false.toJS).toJS,
      );
    }
    await pca.logoutRedirect(request).toDart;
  }
}
