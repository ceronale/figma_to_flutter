import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import 'app_text_button.dart';

class AppPagination extends StatelessWidget {
  const AppPagination({
    super.key,
    required this.page,
    required this.totalPages,
    this.totalItems,
    this.pageSize,
    this.onPrevious,
    this.onNext,
  });

  final int page;
  final int totalPages;
  final int? totalItems;
  final int? pageSize;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final safeTotal = totalPages < 1 ? 1 : totalPages;
    final safePage = page.clamp(1, safeTotal);
    final textTheme = Theme.of(context).textTheme;

    String? rangeLabel;
    if (totalItems != null && pageSize != null && totalItems! > 0) {
      final start = ((safePage - 1) * pageSize!) + 1;
      final end = (safePage * pageSize!).clamp(0, totalItems!);
      rangeLabel = '$start–$end de $totalItems';
    } else if (totalItems != null) {
      rangeLabel = '$totalItems registros';
    }

    final pageInfo = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadii.borderSm,
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            '$safePage / $safeTotal',
            style: textTheme.labelMedium,
          ),
        ),
        if (rangeLabel != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(rangeLabel, style: textTheme.bodySmall),
        ],
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth < 420) {
            return Column(
              children: [
                pageInfo,
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AppTextButton(
                      label: 'Anterior',
                      icon: Icons.chevron_left,
                      onPressed: safePage > 1 ? onPrevious : null,
                    ),
                    AppTextButton(
                      label: 'Siguiente',
                      icon: Icons.chevron_right,
                      iconAlignment: IconAlignment.end,
                      onPressed: safePage < safeTotal ? onNext : null,
                    ),
                  ],
                ),
              ],
            );
          }
          return Row(
            children: [
              AppTextButton(
                label: 'Anterior',
                icon: Icons.chevron_left,
                onPressed: safePage > 1 ? onPrevious : null,
              ),
              const Spacer(),
              pageInfo,
              const Spacer(),
              AppTextButton(
                label: 'Siguiente',
                icon: Icons.chevron_right,
                iconAlignment: IconAlignment.end,
                onPressed: safePage < safeTotal ? onNext : null,
              ),
            ],
          );
        },
      ),
    );
  }
}
