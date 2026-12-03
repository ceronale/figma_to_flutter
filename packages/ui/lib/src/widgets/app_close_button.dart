import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Icon-only close control for overlays / drawers / modals.
class AppCloseButton extends StatelessWidget {
  const AppCloseButton({
    super.key,
    this.onPressed,
    this.tooltip = 'Cerrar',
  });

  final VoidCallback? onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: const Icon(Icons.close, size: 20),
      style: IconButton.styleFrom(
        foregroundColor: AppColors.textSecondary,
        minimumSize: const Size(40, 40),
      ),
    );
  }
}
