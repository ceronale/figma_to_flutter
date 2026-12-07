import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import 'app_text_field.dart';

/// Canonical select — same type scale & padding as [AppTextField].
class AppSelectField<T> extends StatelessWidget {
  const AppSelectField({
    super.key,
    required this.label,
    required this.items,
    this.value,
    this.onChanged,
    this.hint = 'Selecciona...',
    this.enabled = true,
    this.errorText,
  });

  final String label;
  final List<DropdownMenuItem<T>> items;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final String hint;
  final bool enabled;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final valueStyle = textTheme.bodyMedium;
    final mutedStyle = textTheme.bodyMedium?.copyWith(color: AppColors.textMuted);

    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        labelStyle: textTheme.bodySmall,
        errorText: errorText,
        isDense: true,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: AppTextField.fieldPadding,
        border: OutlineInputBorder(borderRadius: AppRadii.borderSm),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.borderSm,
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.borderSm,
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadii.borderSm,
          borderSide: const BorderSide(color: AppColors.accent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadii.borderSm,
          borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
        ),
        errorMaxLines: 2,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          isDense: true,
          value: value,
          style: valueStyle,
          hint: Text(hint, style: mutedStyle),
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
          icon: Container(
            margin: const EdgeInsets.only(left: AppSpacing.sm),
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color: AppColors.primaryDeep,
              borderRadius: AppRadii.borderSm,
            ),
            child: const Icon(
              Icons.expand_more,
              size: 16,
              color: AppColors.surface,
            ),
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
  }
}
