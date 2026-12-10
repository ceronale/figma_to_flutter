import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../models/app_feedback.dart';

/// Colores e ícono de cada [AppFeedbackSeverity] (una sola fuente de verdad
/// para alertas en línea y toasts).
class AppFeedbackStyle {
  const AppFeedbackStyle({
    required this.icon,
    required this.foreground,
    required this.background,
    required this.border,
  });

  final IconData icon;
  final Color foreground;
  final Color background;
  final Color border;

  static AppFeedbackStyle of(AppFeedbackSeverity severity) => switch (severity) {
        AppFeedbackSeverity.info => AppFeedbackStyle(
            icon: Icons.info_outline,
            foreground: AppColors.primary,
            background: AppColors.statusProspecto,
            border: AppColors.info.withValues(alpha: 0.55),
          ),
        AppFeedbackSeverity.success => AppFeedbackStyle(
            icon: Icons.check_circle_outline,
            foreground: AppColors.success,
            background: AppColors.successSoft,
            border: AppColors.success.withValues(alpha: 0.4),
          ),
        AppFeedbackSeverity.warning => AppFeedbackStyle(
            icon: Icons.warning_amber_rounded,
            foreground: AppColors.warning,
            background: AppColors.warningSoft,
            border: AppColors.warning.withValues(alpha: 0.4),
          ),
        AppFeedbackSeverity.error => AppFeedbackStyle(
            icon: Icons.error_outline,
            foreground: AppColors.error,
            background: AppColors.errorSoft,
            border: AppColors.error.withValues(alpha: 0.4),
          ),
      };
}

/// Alerta en línea: se queda junto al contexto (modal, tabla) hasta que el
/// usuario actúa o el estado cambia. Para avisos efímeros usa el toast.
class AppAlert extends StatelessWidget {
  const AppAlert({
    super.key,
    required this.message,
    this.severity = AppFeedbackSeverity.info,
    this.title,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
    this.elevated = false,
  });

  /// Atajo desde un [AppFeedback] (mismo contenido que un toast).
  AppAlert.fromFeedback(
    AppFeedback feedback, {
    Key? key,
    VoidCallback? onDismiss,
    VoidCallback? onAction,
    bool elevated = false,
  }) : this(
          key: key,
          message: feedback.message,
          severity: feedback.severity,
          title: feedback.title,
          actionLabel: feedback.actionLabel,
          onAction: onAction ?? feedback.onAction,
          onDismiss: onDismiss,
          elevated: elevated,
        );

  final String message;
  final AppFeedbackSeverity severity;
  final String? title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

  /// Sombra suave (toast flotante). En línea va plana.
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final style = AppFeedbackStyle.of(severity);
    final text = Theme.of(context).textTheme;
    final hasAction = actionLabel != null && onAction != null;

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: AppRadii.borderSm,
          border: Border.all(color: style.border),
          boxShadow: elevated
              ? [
                  BoxShadow(
                    color: AppColors.textPrimary.withValues(alpha: 0.16),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(style.icon, size: 20, color: style.foreground),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (title != null && title!.trim().isNotEmpty)
                      Text(
                        title!,
                        style: text.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    Text(message, style: text.bodyMedium),
                    if (hasAction) ...[
                      const SizedBox(height: AppSpacing.xs),
                      TextButton(
                        onPressed: onAction,
                        style: TextButton.styleFrom(
                          foregroundColor: style.foreground,
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          alignment: Alignment.centerLeft,
                          textStyle: text.labelLarge?.copyWith(
                            decoration: TextDecoration.underline,
                          ),
                        ),
                        child: Text(actionLabel!),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (onDismiss != null)
              IconButton(
                tooltip: 'Cerrar aviso',
                onPressed: onDismiss,
                iconSize: 18,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                color: style.foreground,
                icon: const Icon(Icons.close),
              ),
          ],
        ),
      ),
    );
  }
}
