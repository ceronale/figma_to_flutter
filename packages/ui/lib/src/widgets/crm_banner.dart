import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

class CrmBanner extends StatelessWidget {
  const CrmBanner({
    super.key,
    this.message =
        'Te recomendamos completar los datos de contacto de tus prospectos.',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          color: AppColors.statusProspecto,
          borderRadius: AppRadii.borderSm,
          border: Border.all(color: AppColors.info.withValues(alpha: 0.55)),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline, color: AppColors.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
            ),
          ],
        ),
      ),
    );
  }
}
