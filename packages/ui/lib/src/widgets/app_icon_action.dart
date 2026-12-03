import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Compact icon action for tables / dense toolbars (always with tooltip).
class AppIconAction extends StatelessWidget {
  const AppIconAction({
    super.key,
    required this.tooltip,
    required this.icon,
    this.onPressed,
    this.color,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: tooltip,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        visualDensity: VisualDensity.compact,
        style: IconButton.styleFrom(
          foregroundColor: color ?? AppColors.textSecondary,
          minimumSize: const Size(36, 36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: Icon(icon, size: 18),
      ),
    );
  }
}
