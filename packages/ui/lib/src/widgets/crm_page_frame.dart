import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import 'app_primary_button.dart';

/// Consistent page padding + optional title row for CRM content panes.
class CrmPageFrame extends StatelessWidget {
  const CrmPageFrame({
    super.key,
    required this.child,
    this.header,
    this.footer,
  });

  final Widget child;
  final Widget? header;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final pad = AppBreakpoints.ofCompact(context)
        ? AppSpacing.lg
        : AppSpacing.xxl;
    return ColoredBox(
      color: AppColors.surfaceMuted,
      child: Padding(
        padding: EdgeInsets.fromLTRB(pad, AppSpacing.xl, pad, AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (header != null) ...[
              header!,
              const SizedBox(height: AppSpacing.xl),
            ],
            Expanded(child: child),
            if (footer != null) footer!,
          ],
        ),
      ),
    );
  }
}

class CrmEmptyState extends StatelessWidget {
  const CrmEmptyState({
    super.key,
    required this.title,
    this.subtitle,
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: [
        title,
        if (subtitle != null) subtitle!,
      ].join('. '),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: AppColors.textMuted),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (action != null) ...[
                const SizedBox(height: AppSpacing.xl),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Error / fallo de carga con reintento opcional.
class CrmErrorState extends StatelessWidget {
  const CrmErrorState({
    super.key,
    this.title = 'No se pudo cargar',
    this.subtitle = 'Revisa tu conexión e inténtalo de nuevo.',
    this.onRetry,
    this.retryLabel = 'Reintentar',
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    return CrmEmptyState(
      title: title,
      subtitle: subtitle,
      icon: Icons.error_outline,
      action: onRetry == null
          ? null
          : AppPrimaryButton(
              label: retryLabel,
              icon: Icons.refresh,
              onPressed: onRetry,
            ),
    );
  }
}
