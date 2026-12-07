import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

void main() {
  group('AppInput.validate', () {
    test('mensajes estándar required / select', () {
      expect(
        AppInput.validate(AppInputKind.rif, '', required: true),
        AppInputMessages.required,
      );
      expect(
        AppInput.validateSelect(null),
        AppInputMessages.selectRequired,
      );
      expect(AppInput.validateSelect('ok'), isNull);
    });

    test('RIF válido e inválido', () {
      expect(AppInput.validate(AppInputKind.rif, 'V12345678'), isNull);
      expect(AppInput.validate(AppInputKind.rif, 'J301112223'), isNull);
      expect(
        AppInput.validate(AppInputKind.rif, '123'),
        AppInputMessages.rif,
      );
      expect(
        AppInput.validate(AppInputKind.rif, 'V12'),
        AppInputMessages.rif,
      );
    });

    test('nombre persona y empresa', () {
      expect(
        AppInput.validate(AppInputKind.personName, 'María José'),
        isNull,
      );
      expect(
        AppInput.validate(AppInputKind.personName, 'Ana-Lucia'),
        isNull,
      );
      expect(
        AppInput.validate(AppInputKind.personName, 'Ana@x', required: true),
        AppInputMessages.personName,
      );
      expect(
        AppInput.validate(AppInputKind.companyName, 'Alimentos C.A.'),
        isNull,
      );
    });

    test('monto', () {
      expect(AppInput.validate(AppInputKind.amount, ''), isNull);
      expect(AppInput.validate(AppInputKind.amount, '1500'), isNull);
      expect(AppInput.validate(AppInputKind.amount, '1500.50'), isNull);
      expect(AppInput.validate(AppInputKind.amount, '1500,5'), isNull);
      expect(
        AppInput.validate(AppInputKind.amount, 'abc'),
        AppInputMessages.amount,
      );
    });

    test('comentarios opcionales con tope', () {
      expect(AppInput.validate(AppInputKind.comments, ''), isNull);
      expect(
        AppInput.validate(AppInputKind.comments, 'x' * 501),
        AppInputMessages.maxLength,
      );
    });
  });

  group('AppInput.formatters', () {
    test('RIF fuerza mayúscula y filtra basura', () {
      final f = AppInput.formatters(AppInputKind.rif).last;
      final out = f.formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: 'v12-34 abc',
          selection: TextSelection.collapsed(offset: 10),
        ),
      );
      expect(out.text, 'V1234');
    });

    test('monto solo dígitos y un decimal', () {
      final f = AppInput.formatters(AppInputKind.amount).last;
      final out = f.formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: '12a34.567.8',
          selection: TextSelection.collapsed(offset: 11),
        ),
      );
      expect(out.text, '1234.56');
    });
  });
}
