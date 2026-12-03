import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../data/crm_api_scope.dart';

/// DEBUG ONLY — muestra actor/base de la API.
class DataSourceDebugBadge extends StatelessWidget {
  const DataSourceDebugBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final api = CrmApiScope.maybeOf(context);
    final label = api == null
        ? 'DEBUG · SIN API'
        : 'DEBUG · API  ${api.config.carnetOficial}';

    return IgnorePointer(
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: AppColors.primaryDeep.withValues(alpha: 0.9),
            borderRadius: AppRadii.borderSm,
          ),
          child: Text(
            label.trim(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.surface,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
          ),
        ),
      ),
    );
  }
}
