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
  /// Letras de cualquier idioma (João, Müller, ñ) y marcas de acento
  /// combinadas (NFD). Se usa con `RegExp(..., unicode: true)`.
  static const _letters = r'\p{L}\p{M}';

  /// Apóstrofo recto o tipográfico, ya escapado para una clase de regex.
  static const _apos = "'\u2019";

  /// Caracteres de control (salvo salto de línea y tab).
  static final _controlChars =
      RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]');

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
              RegExp('[$_letters $_apos\\-]', unicode: true),
            ),
          ],
        AppInputKind.companyName => [
            FilteringTextInputFormatter.allow(
              RegExp('[$_letters\\d .,&$_apos\\-()/#:]', unicode: true),
            ),
          ],
        AppInputKind.amount => const [_AmountInputFormatter()],
        AppInputKind.email => [
            FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9._%+@\-]')),
          ],
        AppInputKind.text || AppInputKind.comments => [
            FilteringTextInputFormatter.deny(_controlChars),
          ],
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
          '^[$_letters]+(?:[ $_apos\\-][$_letters]+)*\$',
          unicode: true,
        ).hasMatch(value)
            ? null
            : AppInputMessages.personName,
      AppInputKind.companyName => RegExp(
          '^[\\p{L}\\p{N}][$_letters\\p{N} .,&$_apos\\-()/#:]{0,119}\$',
          unicode: true,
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

  /// Monto en la forma que pide la API: dígitos y, si hay, `.` + decimales
  /// (`"12,5"` → `"12.5"`, `"1.234,56"` → `"1234.56"`). `null` si no es un
  /// monto. No valida largo ni cantidad de decimales (eso lo hace
  /// [validate]).
  static String? normalizeAmount(String raw) {
    final t = raw.replaceAll(RegExp(r'\s'), '');
    if (t.isEmpty || !RegExp(r'^[\d.,]+$').hasMatch(t)) return null;

    final lastDot = t.lastIndexOf('.');
    final lastComma = t.lastIndexOf(',');
    String whole;
    var frac = '';

    if (lastDot >= 0 && lastComma >= 0) {
      // Los dos signos: el último es el decimal, el otro es de miles.
      final idx = lastDot > lastComma ? lastDot : lastComma;
      whole = t.substring(0, idx).replaceAll(RegExp(r'[.,]'), '');
      frac = t.substring(idx + 1);
    } else if (lastDot >= 0 || lastComma >= 0) {
      final sep = lastDot >= 0 ? '.' : ',';
      final parts = t.split(sep);
      if (parts.length > 2) {
        // 1.234.567: miles.
        if (parts.skip(1).any((p) => p.length != 3)) return null;
        whole = parts.join();
      } else if (sep == ',' &&
          parts[1].length == 3 &&
          parts[0].isNotEmpty &&
          parts[0].length <= 3) {
        // "1,234": coma con 3 dígitos = miles (los montos de la API usan
        // punto para decimales).
        whole = parts.join();
      } else {
        whole = parts[0];
        frac = parts[1];
      }
    } else {
      whole = t;
    }

    if (whole.isEmpty) whole = '0';
    if (!RegExp(r'^\d+$').hasMatch(whole)) return null;
    if (frac.isNotEmpty && !RegExp(r'^\d+$').hasMatch(frac)) return null;
    return frac.isEmpty ? whole : '$whole.$frac';
  }

  /// Valor numérico de un monto (`null` si no es un monto).
  static double? parseAmount(String raw) {
    final n = normalizeAmount(raw);
    return n == null ? null : double.tryParse(n);
  }

  /// Formato de dinero para mostrar: "5.000,00". Si no es un número, devuelve [raw].
  static String formatMoney(String raw) {
    final n = parseAmount(raw);
    if (n == null) return raw;
    final fixed = n.abs().toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final grouped = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) grouped.write('.');
      grouped.write(intPart[i]);
    }
    return '${n < 0 ? '-' : ''}$grouped,${parts[1]}';
  }

  static final _rifValid = RegExp(r'^[VEJGPvejgp]\d{5,10}$');
  static final _emailValid = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$',
  );
  static final _amountValid = RegExp(r'^\d{1,15}([.,]\d{1,2})?$');
}

/// Posición del cursor tras formatear: lo formateado antes del cursor, para
/// no mandarlo siempre al final al editar a mitad del texto.
int _cursorAfter(
  TextEditingValue newValue,
  String Function(String) clean,
  String formatted,
) {
  final base = newValue.selection.baseOffset;
  if (base < 0 || base > newValue.text.length) return formatted.length;
  final n = clean(newValue.text.substring(0, base)).length;
  return n > formatted.length ? formatted.length : n;
}

class _RifInputFormatter extends TextInputFormatter {
  const _RifInputFormatter();

  static String _clean(String input) {
    final raw = input.toUpperCase().replaceAll(RegExp(r'[^VEJGP0-9]'), '');
    final buf = StringBuffer();
    for (var i = 0; i < raw.length && buf.length < 12; i++) {
      final ch = raw[i];
      if (buf.isEmpty) {
        if ('VEJGP'.contains(ch)) buf.write(ch);
        continue;
      }
      if (RegExp(r'\d').hasMatch(ch)) buf.write(ch);
    }
    return buf.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = _clean(newValue.text);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: _cursorAfter(newValue, _clean, text),
      ),
    );
  }
}

class _AmountInputFormatter extends TextInputFormatter {
  const _AmountInputFormatter();

  static String _clean(String input, {bool pasted = false}) {
    var t = input.replaceAll(RegExp(r'[^\d.,]'), '');
    // Pegado de un monto con miles ("1.234,56", "1,234.56", "1.234.567"):
    // se normaliza en vez de cortarlo en el primer signo.
    if (pasted) {
      final n = AppInput.normalizeAmount(t);
      if (n != null) t = n;
    }
    final sepIdx = t.indexOf(RegExp(r'[.,]'));
    if (sepIdx >= 0) {
      final head = t.substring(0, sepIdx + 1);
      final tail = t.substring(sepIdx + 1).replaceAll(RegExp(r'[.,]'), '');
      t = head + (tail.length > 2 ? tail.substring(0, 2) : tail);
    }
    if (t.length > 18) t = t.substring(0, 18);
    return t;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final pasted = newValue.text.length - oldValue.text.length > 1;
    final t = _clean(newValue.text, pasted: pasted);
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(
        offset: pasted ? t.length : _cursorAfter(newValue, _clean, t),
      ),
    );
  }
}
