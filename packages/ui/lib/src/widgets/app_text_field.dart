import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Canonical text field — same type scale & padding as [AppSelectField].
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.onChanged,
    this.onEditingComplete,
    this.onSubmitted,
    this.errorText,
    this.obscureText = false,
    this.enabled = true,
    this.maxLines = 1,
    this.minLines,
    this.keyboardType,
    this.textInputAction,
    this.suffix,
    this.prefixIcon,
    this.inputFormatters,
    this.autofocus = false,
  });

  final String label;
  final String? hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onEditingComplete;
  final ValueChanged<String>? onSubmitted;
  final String? errorText;
  final bool obscureText;
  final bool enabled;
  final int? maxLines;
  final int? minLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Widget? suffix;
  final IconData? prefixIcon;
  final List<TextInputFormatter>? inputFormatters;
  final bool autofocus;

  static const fieldPadding = EdgeInsets.symmetric(
    horizontal: AppSpacing.md,
    vertical: AppSpacing.md,
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return TextField(
      controller: controller,
      onChanged: onChanged,
      onEditingComplete: onEditingComplete,
      onSubmitted: onSubmitted,
      obscureText: obscureText,
      enabled: enabled,
      maxLines: maxLines,
      minLines: minLines,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      autofocus: autofocus,
      style: textTheme.bodyMedium,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: textTheme.bodySmall,
        hintText: hint,
        hintStyle: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        errorText: errorText,
        isDense: true,
        filled: true,
        fillColor: AppColors.surface,
        prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: 18),
        suffixIcon: suffix,
        contentPadding: fieldPadding,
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
      ),
    );
  }
}
