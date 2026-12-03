import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Compact select for dense lists (no floating label). Same type scale as forms.
class AppInlineSelect<T> extends StatelessWidget {
  const AppInlineSelect({
    super.key,
    required this.items,
    this.value,
    this.onChanged,
    this.hint = 'Selecciona…',
    this.enabled = true,
    this.width,
  });

  final List<DropdownMenuItem<T>> items;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final String hint;
  final bool enabled;

  /// Fixed width; omit inside [Expanded] / flexible parents.
  final double? width;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final valueStyle = textTheme.bodyMedium;
    final mutedStyle =
        textTheme.bodyMedium?.copyWith(color: AppColors.textMuted);

    final field = InputDecorator(
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        border: OutlineInputBorder(borderRadius: AppRadii.borderSm),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.borderSm,
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.borderSm,
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          isDense: true,
          value: value,
          style: valueStyle,
          hint: Text(hint, style: mutedStyle, overflow: TextOverflow.ellipsis),
          items: [
            for (final item in items)
              DropdownMenuItem<T>(
                value: item.value,
                enabled: item.enabled,
                child: DefaultTextStyle.merge(
                  style: valueStyle,
                  child: item.child,
                ),
              ),
          ],
          onChanged: enabled ? onChanged : null,
          icon: const Icon(
            Icons.expand_more,
            size: 18,
            color: AppColors.primaryDeep,
          ),
          selectedItemBuilder: (context) => [
            for (final item in items)
              Align(
                alignment: Alignment.centerLeft,
                child: DefaultTextStyle.merge(
                  style: valueStyle,
                  child: item.child,
                ),
              ),
          ],
        ),
      ),
    );

    if (width == null) return field;
    return SizedBox(width: width, child: field);
  }
}
