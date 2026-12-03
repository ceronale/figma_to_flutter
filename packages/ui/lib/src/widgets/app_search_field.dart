import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    this.hint = 'Buscar',
    this.controller,
    this.onChanged,
    this.width = 280,
  });

  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final field = SizedBox(
      height: 40,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: Theme.of(context).textTheme.bodyMedium,
        decoration: InputDecoration(
          hintText: hint,
          isDense: true,
          suffixIcon: const Icon(Icons.search, size: 20, color: AppColors.info),
          contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          border: OutlineInputBorder(
            borderRadius: AppRadii.borderSm,
            borderSide: const BorderSide(color: AppColors.primaryDeep, width: 1.2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: AppRadii.borderSm,
            borderSide: const BorderSide(color: AppColors.primaryDeep, width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: AppRadii.borderSm,
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
          filled: true,
          fillColor: AppColors.surface,
        ),
      ),
    );
    if (width == null) return field;
    return SizedBox(width: width, child: field);
  }
}
