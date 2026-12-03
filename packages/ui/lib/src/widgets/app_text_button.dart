import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Tertiary / quiet action (Borrar, Aplicar, paginación).
class AppTextButton extends StatelessWidget {
  const AppTextButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.iconAlignment = IconAlignment.start,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconAlignment iconAlignment;

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(
      foregroundColor: AppColors.primary,
      minimumSize: const Size(40, 40),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    );

    if (icon == null) {
      return TextButton(
        onPressed: onPressed,
        style: style,
        child: Text(label),
      );
    }

    return TextButton.icon(
      onPressed: onPressed,
      style: style,
      icon: Icon(icon, size: 18),
      iconAlignment: iconAlignment,
      label: Text(label),
    );
  }
}
