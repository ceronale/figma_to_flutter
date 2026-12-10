import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/app_input.dart';

/// Canonical text field — same type scale & padding as [AppSelectField].
///
/// Usa [kind] para teclado + formatters estándar del CRM.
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
    this.readOnly = false,
    this.maxLines = 1,
    this.minLines,
    this.keyboardType,
    this.textInputAction,
    this.suffix,
    this.prefixIcon,
    this.inputFormatters,
    this.autofocus = false,
    this.kind,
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

  /// Solo lectura: se ve activo (no gris) pero no se puede editar.
  final bool readOnly;
  final int? maxLines;
  final int? minLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Widget? suffix;
  final IconData? prefixIcon;
  final List<TextInputFormatter>? inputFormatters;
  final bool autofocus;

  /// Si se setea, aplica teclado + máscaras de [AppInput] (se pueden
  /// combinar con [inputFormatters] extra).
  final AppInputKind? kind;

  static const fieldPadding = EdgeInsets.symmetric(
    horizontal: AppSpacing.md,
    vertical: AppSpacing.md,
  );

  static const _errorBorder = BorderSide(color: AppColors.error);
  static const _focusErrorBorder =
      BorderSide(color: AppColors.error, width: 1.4);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final resolvedKeyboard = keyboardType ??
        (kind == null ? null : AppInput.keyboardType(kind!));
    final resolvedFormatters = <TextInputFormatter>[
      if (kind != null) ...AppInput.formatters(kind!),
      ...?inputFormatters,
    ];

    return TextField(
      controller: controller,
      onChanged: onChanged,
      onEditingComplete: onEditingComplete,
      onSubmitted: onSubmitted,
      obscureText: obscureText,
      enabled: enabled,
      readOnly: readOnly,
      maxLines: maxLines,
      minLines: minLines,
      keyboardType: resolvedKeyboard,
      textInputAction: textInputAction,
      inputFormatters:
          resolvedFormatters.isEmpty ? null : resolvedFormatters,
      autofocus: autofocus,
      style: textTheme.bodyMedium,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: textTheme.bodySmall,
        hintText: hint,
        hintStyle: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        errorText: errorText,
        errorMaxLines: 2,
        isDense: true,
        filled: true,
        fillColor: readOnly ? AppColors.surfaceAlt : AppColors.surface,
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
          borderSide: _errorBorder,
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadii.borderSm,
          borderSide: _focusErrorBorder,
        ),
      ),
    );
  }
}
