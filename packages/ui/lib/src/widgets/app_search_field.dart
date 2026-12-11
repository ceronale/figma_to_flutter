import 'dart:async';

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Campo de búsqueda: largo acotado, sin caracteres de control y con un
/// debounce corto para no refiltrar la tabla en cada tecla (vaciar el campo
/// se notifica al instante).
class AppSearchField extends StatefulWidget {
  const AppSearchField({
    super.key,
    this.hint = 'Buscar',
    this.controller,
    this.onChanged,
    this.width = 280,
    this.maxLength = 80,
    this.debounce = const Duration(milliseconds: 180),
  });

  /// Largo máximo del texto buscado.
  final int maxLength;

  /// Espera antes de avisar un cambio ([Duration.zero] = sin espera).
  final Duration debounce;

  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final double? width;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _changed(String value) {
    final cb = widget.onChanged;
    if (cb == null) return;
    _timer?.cancel();
    if (value.isEmpty || widget.debounce == Duration.zero) {
      cb(value);
      return;
    }
    _timer = Timer(widget.debounce, () => cb(value));
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width;
    final field = SizedBox(
      height: 40,
      child: TextField(
        controller: widget.controller,
        onChanged: _changed,
        inputFormatters: [
          LengthLimitingTextInputFormatter(widget.maxLength),
          FilteringTextInputFormatter.deny(
            RegExp(r'[\u0000-\u001F\u007F]'),
          ),
        ],
        style: Theme.of(context).textTheme.bodyMedium,
        decoration: InputDecoration(
          hintText: widget.hint,
          isDense: true,
          suffixIcon: const Icon(Icons.search, size: 20, color: AppColors.info),
          contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          border: OutlineInputBorder(
            borderRadius: AppRadii.borderSm,
            borderSide:
                const BorderSide(color: AppColors.primaryDeep, width: 1.2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: AppRadii.borderSm,
            borderSide:
                const BorderSide(color: AppColors.primaryDeep, width: 1.2),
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
