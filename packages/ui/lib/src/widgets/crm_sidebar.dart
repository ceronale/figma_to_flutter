import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

enum CrmNavItem { resumen, negociosActivos, negociosLogrados, agenda }

class CrmSidebar extends StatelessWidget {
  const CrmSidebar({
    super.key,
    required this.selected,
    this.onSelect,
    this.width = 220,
    this.compact = false,
  });

  final CrmNavItem selected;
  final ValueChanged<CrmNavItem>? onSelect;
  final double width;
  final bool compact;

  static IconData iconFor(CrmNavItem item) => switch (item) {
        CrmNavItem.resumen => Icons.dashboard_outlined,
        CrmNavItem.negociosActivos => Icons.table_rows_outlined,
        CrmNavItem.negociosLogrados => Icons.emoji_events_outlined,
        CrmNavItem.agenda => Icons.calendar_month_outlined,
      };

  static String labelFor(CrmNavItem item) => switch (item) {
        CrmNavItem.resumen => 'Resumen',
        CrmNavItem.negociosActivos => 'Negocios activos',
        CrmNavItem.negociosLogrados => 'Negocios logrados',
        CrmNavItem.agenda => 'Agenda',
      };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Navegación principal',
      child: ColoredBox(
        color: AppColors.surfaceMuted,
        child: SizedBox(
          width: width.isFinite ? width : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in CrmNavItem.values) _item(context, item),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, CrmNavItem item) {
    final isSelected = item == selected;
    final label = labelFor(item);
    final icon = iconFor(item);

    final child = InkWell(
      onTap: onSelect == null ? null : () => onSelect!(item),
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.enter,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.sm : AppSpacing.xl,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.statusProspecto
              : AppColors.surfaceMuted,
          border: Border(
            left: BorderSide(
              color: isSelected ? AppColors.accent : AppColors.surfaceMuted,
              width: 3,
            ),
          ),
        ),
        child: compact
            ? Icon(
                icon,
                color: isSelected ? AppColors.primaryDeep : AppColors.textSecondary,
              )
            : Row(
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: isSelected ? AppColors.primaryDeep : AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                            color: AppColors.textPrimary,
                          ),
                    ),
                  ),
                ],
              ),
      ),
    );

    return Tooltip(
      message: label,
      waitDuration: const Duration(milliseconds: 400),
      child: child,
    );
  }
}
