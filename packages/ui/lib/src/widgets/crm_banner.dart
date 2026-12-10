import 'package:flutter/material.dart';

import '../models/app_feedback.dart';
import 'app_alert.dart';

/// Aviso informativo de página (variante info de [AppAlert]).
class CrmBanner extends StatelessWidget {
  const CrmBanner({
    super.key,
    this.message =
        'Te recomendamos completar los datos de contacto de tus prospectos.',
  });

  final String message;

  @override
  Widget build(BuildContext context) =>
      AppAlert(message: message, severity: AppFeedbackSeverity.info);
}