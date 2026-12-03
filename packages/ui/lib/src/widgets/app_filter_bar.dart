import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import 'app_text_button.dart';

/// Layout compartido: toolbar (Agenda) o form (modal).
enum AppFilterBarLayout { toolbar, form }

/// Contenedor mínimo de filtros — sin chrome extra.
class AppFilterBar extends StatelessWidget {
  const AppFilterBar({
    super.key,
    required this.children,
    this.layout = AppFilterBarLayout.toolbar,
    this.onClear,
    this.clearLabel = 'Limpiar filtros',
    this.activeCount = 0,
    this.enabled = true,
    this.fieldWidth = 200,
  });

  final List<Widget> children;
  final AppFilterBarLayout layout;
  final VoidCallback? onClear;
  final String clearLabel;
  final int activeCount;
  final bool enabled;
  final double fieldWidth;

  @override
  Widget build(BuildContext context) {
    final clearEnabled = enabled && onClear != null && activeCount > 0;
    final clear = onClear == null
        ? null
        : AppTextButton(
            label: clearLabel,
            icon: Icons.filter_alt_off_outlined,
            onPressed: clearEnabled ? onClear : null,
          );

    if (layout == AppFilterBarLayout.form) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            children[i],
          ],
        ],
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: AppRadii.borderMd,
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final child in children)
              SizedBox(width: fieldWidth, child: child),
            if (clear != null) clear,
          ],
        ),
      ),
    );
  }
}
