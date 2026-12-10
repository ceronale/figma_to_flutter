import 'package:flutter/foundation.dart';

/// Tipo de aviso al usuario (define color, ícono y duración por defecto).
enum AppFeedbackSeverity { info, success, warning, error }

/// Aviso efímero (toast) o en línea (alerta). Es un dato puro: no sabe de la
/// API; quien lo crea decide el texto.
@immutable
class AppFeedback {
  const AppFeedback({
    required this.message,
    this.severity = AppFeedbackSeverity.info,
    this.title,
    this.actionLabel,
    this.onAction,
    this.duration,
  });

  const AppFeedback.success(String message, {String? title})
      : this(
          message: message,
          title: title,
          severity: AppFeedbackSeverity.success,
        );

  const AppFeedback.warning(String message, {String? title})
      : this(
          message: message,
          title: title,
          severity: AppFeedbackSeverity.warning,
        );

  const AppFeedback.error(
    String message, {
    String? title,
    String? actionLabel,
    VoidCallback? onAction,
  }) : this(
          message: message,
          title: title,
          severity: AppFeedbackSeverity.error,
          actionLabel: actionLabel,
          onAction: onAction,
        );

  final AppFeedbackSeverity severity;
  final String message;
  final String? title;

  /// Acción opcional del aviso (p. ej. "Reintentar").
  final String? actionLabel;
  final VoidCallback? onAction;

  /// `null` = duración por defecto según [severity] (ver [effectiveDuration]).
  final Duration? duration;

  bool get hasAction => actionLabel != null && onAction != null;

  /// Éxito/info se van solos rápido; los errores se quedan más para poder
  /// leerlos (y más aún si traen una acción).
  Duration get effectiveDuration {
    if (duration != null) return duration!;
    return switch (severity) {
      AppFeedbackSeverity.success => const Duration(seconds: 4),
      AppFeedbackSeverity.info => const Duration(seconds: 5),
      AppFeedbackSeverity.warning => const Duration(seconds: 6),
      AppFeedbackSeverity.error =>
        hasAction ? const Duration(seconds: 10) : const Duration(seconds: 8),
    };
  }

  /// Dos avisos iguales (mismo tipo, título y texto) se consideran el mismo.
  bool sameContentAs(AppFeedback other) =>
      severity == other.severity &&
      title == other.title &&
      message == other.message;
}
