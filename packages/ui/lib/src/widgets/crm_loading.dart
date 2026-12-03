import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Inline / page-level loading indicator (tokens + a11y).
class CrmLoading extends StatelessWidget {
  const CrmLoading({
    super.key,
    this.message = 'Cargando…',
    this.size = 28,
  });

  final String message;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: message,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: size,
              height: size,
              child: const CircularProgressIndicator(
                strokeWidth: 3,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              message,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-pane busy overlay (scrim + spinner). Use above tables/forms.
class CrmBusyOverlay extends StatelessWidget {
  const CrmBusyOverlay({
    super.key,
    required this.busy,
    required this.child,
    this.message = 'Cargando…',
  });

  final bool busy;
  final Widget child;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (busy)
          Positioned.fill(
            child: AbsorbPointer(
              child: ColoredBox(
                color: AppColors.surface.withValues(alpha: 0.72),
                child: CrmLoading(message: message),
              ),
            ),
          ),
      ],
    );
  }
}
