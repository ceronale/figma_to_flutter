import 'package:flutter/material.dart';

import 'app_select_field.dart';

/// Select de filtros — mismo look que [AppSelectField] (kit del CRM).
class AppFilterSelect<T> extends StatelessWidget {
  const AppFilterSelect({
    super.key,
    required this.label,
    required this.items,
    this.value,
    this.onChanged,
    this.hint = 'Todos',
    this.enabled = true,
    this.optional = true,
  });

  final String label;
  final List<DropdownMenuItem<T>> items;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final String hint;
  final bool enabled;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return AppSelectField<T>(
      label: optional ? '$label (Opcional)' : label,
      value: value,
      items: items,
      hint: hint,
      enabled: enabled,
      onChanged: onChanged,
    );
  }
}
