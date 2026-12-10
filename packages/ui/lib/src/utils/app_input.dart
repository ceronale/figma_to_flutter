import 'package:flutter/services.dart';

/// Tipos de input del CRM — formatters + validación + mensajes unificados.
enum AppInputKind {
  /// Texto libre corto (motivo, etc.).
  text,

  /// Persona / contacto: letras, espacios, acentos.
  personName,

  /// Empresa / cliente: letras, números, espacios y signos básicos.
  companyName,

  /// Cédula/RIF venezolano: letra + dígitos.
  rif,

  /// Monto numérico (entero o decimal).
  amount,

  /// Comentarios / notas largas.
  comments,

  /// Correo electrónico (login).
  email,
}

/// Mensajes de error estándar (siempre iguales en UI).
abstract final class AppInputMessages {
  static const required = 'Campo obligatorio';
  static const selectRequired = 'Selecciona una opción';
  static const rif =
      'Formato inválido. Usa letra (V/E/J/G/P) y números, ej. V12345678';
  static const personName = 'Solo letras, espacios y acentos';
  static const companyName = 'Caracteres no permitidos en el nombre';
  static const amount = 'Ingresa un monto válido (solo números)';
  static const email = 'Ingresa un correo válido, ej. nombre@empresa.com';
  static const maxLength = 'Supera el máximo de caracteres permitido';
}

/// API única para teclado, máscaras y validación de [AppTextField].
abstract final class AppInput {
  static const _letters = r"a-zA-ZáéíóúÁÉÍÓÚñÑüÜàèìòùÀÈÌÒÙäëïöÄËÏÖçÇ";

  static int maxLength(AppInputKind kind) => switch (kind) {
        AppInputKind.rif => 12,
        AppInputKind.personName => 80,
        AppInputKind.companyName => 120,
        AppInputKind.amount => 18,
        AppInputKind.text => 120,
        AppInputKind.comments => 500,
        AppInputKind.email => 254,
      };

  static TextInputType? keyboardType(AppInputKind kind) => switch (kind) {
        AppInputKind.amount =>
          const TextInputType.numberWithOptions(decimal: true),
        AppInputKind.rif => TextInputType.visiblePassword,
        AppInputKind.email => TextInputType.emailAddress,
        _ => TextInputType.text,
      };

  static List<TextInputFormatter> formatters(AppInputKind kind) {
    final max = maxLength(kind);
    return [
      LengthLimitingTextInputFormatter(max),
      ...switch (kind) {
        AppInputKind.rif => const [_RifInputFormatter()],
        AppInputKind.personName => [
            FilteringTextInputFormatter.allow(
              RegExp('[$_letters \'\\-]'),
            ),
          ],
        AppInputKind.companyName => [
            FilteringTextInputFormatter.allow(
              RegExp('[$_letters\\d .,&\'\\-]'),
            ),
          ],
        AppInputKind.amount => const [_AmountInputFormatter()],
        AppInputKind.email => [
            FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9._%+@\-]')),
          ],
        AppInputKind.text || AppInputKind.comments => const [],
      },
    ];
  }

  /// `null` = válido. Mensajes siempre desde [AppInputMessages].
  static String? validate(
    AppInputKind kind,
    String raw, {
    bool required = false,
  }) {
    final value = raw.trim();
    if (value.isEmpty) {
      return required ? AppInputMessages.required : null;
    }
    if (value.length > maxLength(kind)) {
      return AppInputMessages.maxLength;
    }
    return switch (kind) {
      AppInputKind.rif =>
        _rifValid.hasMatch(value.toUpperCase()) ? null : AppInputMessages.rif,
      AppInputKind.personName => RegExp(
          '^[$_letters]+(?:[ \'\\-][$_letters]+)*\$',
        ).hasMatch(value)
            ? null
            : AppInputMessages.personName,
      AppInputKind.companyName => RegExp(
          '^[$_letters\\d][$_letters\\d .,&\'\\-]{0,119}\$',
        ).hasMatch(value)
            ? null
            : AppInputMessages.companyName,
      AppInputKind.amount =>
        _amountValid.hasMatch(value) ? null : AppInputMessages.amount,
      AppInputKind.email =>
        _emailValid.hasMatch(value) ? null : AppInputMessages.email,
      AppInputKind.text || AppInputKind.comments => null,
    };
  }

  static String? validateSelect(Object? value, {bool required = true}) {
    if (!required) return null;
    if (value == null) return AppInputMessages.selectRequired;
    if (value is String && value.trim().isEmpty) {
      return AppInputMessages.selectRequired;
    }
    return null;
  }

  static final _rifValid = RegExp(r'^[VEJGPvejgp]\d{5,10}$');
  static final _emailValid = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$',
  );
  static final _amountValid = RegExp(r'^\d{1,15}([.,]\d{1,2})?$');
}

class _RifInputFormatter extends TextInputFormatter {
  const _RifInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw =
        newValue.text.toUpperCase().replaceAll(RegExp(r'[^VEJGP0-9]'), '');
    final buf = StringBuffer();
    for (var i = 0; i < raw.length && buf.length < 12; i++) {
      final ch = raw[i];
      if (buf.isEmpty) {
        if ('VEJGP'.contains(ch)) buf.write(ch);
        continue;
      }
      if (RegExp(r'\d').hasMatch(ch)) buf.write(ch);
    }
    final text = buf.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class _AmountInputFormatter extends TextInputFormatter {
  const _AmountInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var t = newValue.text.replaceAll(RegExp(r'[^\d.,]'), '');
    final sepIdx = t.indexOf(RegExp(r'[.,]'));
    if (sepIdx >= 0) {
      final head = t.substring(0, sepIdx + 1);
      final tail = t.substring(sepIdx + 1).replaceAll(RegExp(r'[.,]'), '');
      t = head + (tail.length > 2 ? tail.substring(0, 2) : tail);
    }
    if (t.length > 18) t = t.substring(0, 18);
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}
