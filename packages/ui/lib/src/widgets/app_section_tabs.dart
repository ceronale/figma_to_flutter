import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Underline section tabs (detalle / editar gestión).
class AppSectionTabs extends StatelessWidget {
  const AppSectionTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    this.onSelected,
    this.enabled = true,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int>? onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.sm,
      children: [
        for (var i = 0; i < labels.length; i++)
          _Tab(
            label: labels[i],
            selected: i == selectedIndex,
            onTap: !enabled || onSelected == null
                ? null
                : () => onSelected!(i),
          ),
      ],
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.selected,
    this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.borderSm,
      child: Container(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? AppColors.accent : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                color: selected
                    ? AppColors.primaryDeep
                    : AppColors.textSecondary,
              ),
        ),
      ),
    );
  }
}
