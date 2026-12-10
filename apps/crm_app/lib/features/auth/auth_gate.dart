import 'package:crm_api/crm_api.dart';
import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import 'auth_view_model.dart';

/// Decide qué ve el usuario: verificación, login o la app autenticada.
///
/// [signedInBuilder] se reconstruye desde cero en cada inicio de sesión
/// (otro oficial = estado y cachés nuevos).
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.viewModel,
    required this.signedInBuilder,
    this.microsoft = false,
  });

  final AuthViewModel viewModel;
  final Widget Function(BuildContext context, Session session) signedInBuilder;

  /// Login con Microsoft (sin campo de correo).
  final bool microsoft;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  int _generation = 0;
  AuthStatus? _last;

  @override
  void initState() {
    super.initState();
    widget.viewModel.restore();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        if (vm.status == AuthStatus.signedIn && _last != AuthStatus.signedIn) {
          _generation++;
        }
        _last = vm.status;

        final Widget child = switch (vm.status) {
          AuthStatus.restoring => const AuthSplash(key: ValueKey('splash')),
          AuthStatus.signedIn => KeyedSubtree(
              key: ValueKey('app-$_generation'),
              child: widget.signedInBuilder(context, vm.user),
            ),
          AuthStatus.signedOut || AuthStatus.signingIn => LoginScreen(
              key: const ValueKey('login'),
              microsoft: widget.microsoft,
              loading: vm.status == AuthStatus.signingIn,
              errorTitle: vm.errorTitle,
              errorMessage: vm.errorMessage,
              lockedSeconds: vm.lockedSeconds,
              onDismissError: vm.dismissError,
              onSubmit: vm.signIn,
            ),
        };
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: child,
        );
      },
    );
  }
}
