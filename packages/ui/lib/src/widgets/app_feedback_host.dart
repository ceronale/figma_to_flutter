import 'dart:async';

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../models/app_feedback.dart';
import '../models/app_feedback_controller.dart';
import 'app_alert.dart';

/// Expone el [AppFeedbackController] al árbol.
class AppFeedbackScope extends InheritedWidget {
  const AppFeedbackScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final AppFeedbackController controller;

  static AppFeedbackController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AppFeedbackScope>()
      ?.controller;

  static AppFeedbackController of(BuildContext context) {
    final c = maybeOf(context);
    assert(c != null, 'AppFeedbackScope not found in tree');
    return c!;
  }

  @override
  bool updateShouldNotify(AppFeedbackScope oldWidget) =>
      oldWidget.controller != controller;
}

/// Pinta los toasts encima de la app. Ponlo en `MaterialApp.builder`:
/// arriba a la derecha en escritorio y abajo, a todo el ancho, en móvil.
///
/// Trae su propio [Overlay] porque `builder` queda por encima del Navigator
/// (y los tooltips/botones del toast necesitan uno).
class AppFeedbackHost extends StatefulWidget {
  const AppFeedbackHost({
    super.key,
    required this.controller,
    required this.child,
  });

  final AppFeedbackController controller;
  final Widget child;

  @override
  State<AppFeedbackHost> createState() => _AppFeedbackHostState();
}

class _AppFeedbackHostState extends State<AppFeedbackHost> {
  late final OverlayEntry _appEntry = OverlayEntry(builder: (_) => widget.child);
  late final OverlayEntry _toastEntry = OverlayEntry(
    builder: (_) => _ToastLayer(controller: widget.controller),
  );

  @override
  void didUpdateWidget(AppFeedbackHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    _appEntry.markNeedsBuild();
    _toastEntry.markNeedsBuild();
  }

  @override
  void dispose() {
    _appEntry.remove();
    _toastEntry.remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFeedbackScope(
      controller: widget.controller,
      child: Overlay(initialEntries: [_appEntry, _toastEntry]),
    );
  }
}
class _ToastLayer extends StatelessWidget {
  const _ToastLayer({required this.controller});

  final AppFeedbackController controller;

  @override
  Widget build(BuildContext context) {
    final compact = AppBreakpoints.ofCompact(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final entries = controller.entries;
        if (entries.isEmpty) return const SizedBox.shrink();
        return SafeArea(
          child: Align(
            alignment: compact ? Alignment.bottomCenter : Alignment.topRight,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.xl,
                // Bajo la barra superior (56) en escritorio.
                compact ? AppSpacing.xl : 56 + AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final e in entries)
                      Padding(
                        key: ValueKey(e.id),
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: AppToast(
                          feedback: e.feedback,
                          onDismiss: () => controller.dismiss(e.id),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Aviso efímero: entra con un fundido corto, se cierra solo, se pausa con el
/// mouse encima y siempre se puede cerrar a mano.
class AppToast extends StatefulWidget {
  const AppToast({
    super.key,
    required this.feedback,
    required this.onDismiss,
  });

  final AppFeedback feedback;
  final VoidCallback onDismiss;

  @override
  State<AppToast> createState() => _AppToastState();
}

class _AppToastState extends State<AppToast> {
  Timer? _timer;
  final _clock = Stopwatch();
  late Duration _remaining = widget.feedback.effectiveDuration;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    _clock
      ..reset()
      ..start();
    _timer = Timer(_remaining, widget.onDismiss);
  }

  void _pause() {
    _timer?.cancel();
    _clock.stop();
    final left = _remaining - _clock.elapsed;
    _remaining = left < const Duration(seconds: 2)
        ? const Duration(seconds: 2)
        : left;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.feedback;
    final reduce = AppMotion.reduce(context);
    final alert = MouseRegion(
      onEnter: (_) => _pause(),
      onExit: (_) => _start(),
      child: Material(
        type: MaterialType.transparency,
        child: AppAlert.fromFeedback(
          f,
          elevated: true,
          onDismiss: widget.onDismiss,
          onAction: f.hasAction
              ? () {
                  widget.onDismiss();
                  f.onAction!();
                }
              : null,
        ),
      ),
    );
    if (reduce) return alert;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.normal,
      curve: AppMotion.enter,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * -8), child: child),
      ),
      child: alert,
    );
  }
}
