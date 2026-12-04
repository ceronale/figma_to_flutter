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

    final pageChip = Container(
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
    );

    return Material(
      color: AppColors.surfaceMuted,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          0,
          AppSpacing.sm,
          0,
          AppSpacing.xs,
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            final compact = c.maxWidth < 520;
            if (compact) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      pageChip,
                      if (rangeLabel != null)
                        Text(rangeLabel, style: textTheme.bodySmall),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Flexible(
                        child: AppTextButton(
                          label: 'Anterior',
                          icon: Icons.chevron_left,
                          onPressed: safePage > 1 ? onPrevious : null,
                        ),
                      ),
                      Flexible(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: AppTextButton(
                            label: 'Siguiente',
                            icon: Icons.chevron_right,
                            iconAlignment: IconAlignment.end,
                            onPressed: safePage < safeTotal ? onNext : null,
                          ),
                        ),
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
                pageChip,
                if (rangeLabel != null) ...[
                  const SizedBox(width: AppSpacing.md),
                  Text(rangeLabel, style: textTheme.bodySmall),
                ],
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
      ),
    );
  }
}
