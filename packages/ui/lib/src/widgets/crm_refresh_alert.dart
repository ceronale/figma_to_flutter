import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../models/app_feedback.dart';
import 'app_alert.dart';

/// Alerta de página cuando falla una recarga pero ya hay datos a la vista:
/// se conservan los datos y se ofrece reintentar (sin tapar la tabla).
class CrmRefreshAlert extends StatelessWidget {
  const CrmRefreshAlert({
    super.key,
    required this.message,
    this.title = 'No se pudo actualizar',
    this.onRetry,
    this.onDismiss,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppAlert(
        severity: AppFeedbackSeverity.error,
        title: title,
        message: '$message Se muestran los datos anteriores.',
        actionLabel: onRetry == null ? null : 'Reintentar',
        onAction: onRetry,
        onDismiss: onDismiss,
      ),
    );
  }
}