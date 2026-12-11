import 'package:crm_api/crm_api.dart';
import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:ui/ui.dart';

import 'app_home.dart';
import 'core/feedback/feedback_sink.dart';
import 'data/app_dependencies.dart';
import 'data/app_scope.dart';
import 'debug/data_source_badge.dart';
import 'features/auth/auth_config.dart';
import 'features/auth/auth_gate.dart';
import 'features/auth/auth_service.dart';
import 'features/auth/auth_view_model.dart';
import 'features/auth/msal_client.dart';
import 'features/auth/session_storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Expone el árbol a lectores/browser automation (QA web).
  if (kIsWeb) {
    SemanticsBinding.instance.ensureSemantics();
  }
  runApp(const CrmApp());
}

class CrmApp extends StatefulWidget {
  const CrmApp({super.key, this.authService, this.config});

  /// Para tests/integraciones; por defecto según `AUTH_MODE`.
  final AuthService? authService;
  final ApiConfig? config;

  @override
  State<CrmApp> createState() => _CrmAppState();
}

class _CrmAppState extends State<CrmApp> {
  final AppFeedbackController _feedback = AppFeedbackController();
  late final ApiConfig _config = widget.config ?? ApiConfig.fromEnvironment();
  EntraAuthService? _entra;

  late final MutableSessionProvider _session = MutableSessionProvider(
    baseAuthorization: AuthConfig.baseAuthorization,
    // Con Microsoft, cada petición pide el token a MSAL (en silencio).
    tokenRefresher: AuthConfig.usesMicrosoft
        ? ({bool force = false}) async => await _entra?.bearer(force: force)
        : null,
  );

  /// Solo para consultar el directorio al iniciar sesión; la app autenticada
  /// usa su propio contenedor (ver [_buildAuthed]).
  late final CrmApiContainer _loginApi =
      CrmApiContainer(_config, session: _session);
  late final AuthViewModel _auth = AuthViewModel(
    service: widget.authService ?? _defaultService(),
    session: _session,
    devSession: AuthConfig.devSession,
    requiresEmail: !AuthConfig.showsMicrosoftLogin,
  );

  AuthService _defaultService() {
    final directory = CatalogOficialDirectory(_loginApi.catalogRepository);
    if (AuthConfig.usesMicrosoft) {
      return _entra = EntraAuthService(
        msal: createMsalClient(EntraConfig.fromEnvironment()),
        directory: directory,
        session: _session,
      );
    }
    if (AuthConfig.isDemo) {
      return DemoAuthService(
        directory: directory,
        baseAuthorization: AuthConfig.baseAuthorization,
        demoEmail: AuthConfig.demoUser,
      );
    }
    return ApiOficialAuthService(
      directory: directory,
      storage: SharedPrefsSessionStorage(),
      baseAuthorization: AuthConfig.baseAuthorization,
    );
  }

  @override
  void dispose() {
    _auth.dispose();
    _session.dispose();
    _loginApi.dispose();
    _feedback.dispose();
    super.dispose();
  }

  Widget _buildAuthed(BuildContext context, Session _) => _AuthedApp(
        config: _config,
        session: _session,
        feedback: ControllerFeedbackSink(_feedback),
        // Con el login apagado no hay a dónde salir.
        onSignOut: AuthConfig.isOff ? null : _auth.signOut,
      );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gestión de Negocios DESA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: AuthGate(
        viewModel: _auth,
        signedInBuilder: _buildAuthed,
        microsoft: AuthConfig.showsMicrosoftLogin,
      ),
      builder: (context, child) {
        return AppFeedbackHost(
          controller: _feedback,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}

/// App autenticada: contenedor y dependencias propios de esta sesión, así un
/// cierre de sesión no deja datos ni cachés del oficial anterior.
class _AuthedApp extends StatefulWidget {
  const _AuthedApp({
    required this.config,
    required this.session,
    required this.feedback,
    this.onSignOut,
  });

  final ApiConfig config;
  final SessionProvider session;
  final FeedbackSink feedback;
  final VoidCallback? onSignOut;

  @override
  State<_AuthedApp> createState() => _AuthedAppState();
}

class _AuthedAppState extends State<_AuthedApp> {
  late final CrmApiContainer _api =
      CrmApiContainer(widget.config, session: widget.session);
  late final AppDependencies _deps = AppDependencies.fromContainer(
    _api,
    feedback: widget.feedback,
    onSignOut: widget.onSignOut,
  );

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
        dependencies: _deps,
        child: Stack(
          children: [
            const Positioned.fill(child: AppHome()),
            // Solo en desarrollo: nunca muestra el carnet en builds release.
            if (!kReleaseMode)
              const Positioned(
                right: 10,
                bottom: 10,
                child: DataSourceDebugBadge(),
              ),
          ],
        ),
      );
}
