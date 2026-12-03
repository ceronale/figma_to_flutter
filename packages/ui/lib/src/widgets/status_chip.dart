import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../models/opportunity.dart';

/// Status **badge** (read-only). Never looks like a select — no chevron.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.status,
    this.dense = false,
  });

  final OpportunityStatus status;
  final bool dense;

  Color _bg(AppTokens tokens) => switch (status) {
        OpportunityStatus.enAnalisis ||
        OpportunityStatus.negociacion =>
          tokens.statusAnalisis,
        OpportunityStatus.prospecto => tokens.statusProspecto,
        OpportunityStatus.noLogrado => tokens.statusNoLogrado,
        OpportunityStatus.logrado => tokens.statusLogrado,
      };

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final labelStyle = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: dense ? 11 : 12,
          height: 1.2,
        );

    return Semantics(
      label: 'Estatus ${status.label}',
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            minHeight: dense ? 24 : 28,
            maxWidth: 200,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: dense ? AppSpacing.sm : AppSpacing.md,
            vertical: dense ? AppSpacing.xxs : AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: _bg(tokens),
            borderRadius: AppRadii.borderMd,
            border: Border.all(color: AppColors.border.withValues(alpha: 0.65)),
          ),
          child: Text(
            status.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: labelStyle,
          ),
        ),
      ),
    );
  }
}
