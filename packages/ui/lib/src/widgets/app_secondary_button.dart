import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Outlined secondary action (Cancelar / secundaria).
class AppSecondaryButton extends StatelessWidget {
  const AppSecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = OutlinedButton.styleFrom(
      foregroundColor: AppColors.primaryDeep,
      side: const BorderSide(color: AppColors.primary),
      minimumSize: const Size(48, 40),
      shape: RoundedRectangleBorder(borderRadius: AppRadii.borderSm),
    );

    if (icon == null) {
      return OutlinedButton(
        onPressed: onPressed,
        style: style,
        child: Text(label),
      );
    }

    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: style,
    );
  }
}
