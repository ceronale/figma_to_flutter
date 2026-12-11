import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

TextEditingValue _apply(
  AppInputKind kind,
  String oldText,
  String newText, {
  int? cursor,
}) {
  var v = TextEditingValue(
    text: newText,
    selection: TextSelection.collapsed(offset: cursor ?? newText.length),
  );
  final old = TextEditingValue(text: oldText);
  for (final f in AppInput.formatters(kind)) {
    v = f.formatEditUpdate(old, v);
  }
  return v;
}

void main() {
  group('normalizeAmount / parseAmount', () {
    test('formas habituales', () {
      expect(AppInput.normalizeAmount('100'), '100');
      expect(AppInput.normalizeAmount('100.50'), '100.50');
      expect(AppInput.normalizeAmount('12,5'), '12.5');
      expect(AppInput.normalizeAmount('1.234,56'), '1234.56');
      expect(AppInput.normalizeAmount('1,234.56'), '1234.56');
      expect(AppInput.normalizeAmount('1.234.567'), '1234567');
      expect(AppInput.normalizeAmount('1,234'), '1234');
      expect(AppInput.normalizeAmount(' 7 '), '7');
    });

    test('no montos devuelven null', () {
      for (final bad in ['', 'abc', '1.2.3x', '1..2', '--1']) {
        expect(AppInput.normalizeAmount(bad), isNull, reason: bad);
      }
    });

    test('parseAmount: "12,5" ya no se vuelve 125', () {
      expect(AppInput.parseAmount('12,5'), 12.5);
      expect(AppInput.parseAmount('1234,56'), 1234.56);
      expect(AppInput.parseAmount('0.00'), 0);
      expect(AppInput.parseAmount('x'), isNull);
    });
  });

  group('formatter de monto', () {
    test('escribir tecla a tecla no cambia', () {
      expect(_apply(AppInputKind.amount, '12.', '12.5').text, '12.5');
      expect(_apply(AppInputKind.amount, '12.5', '12.5.').text, '12.5');
      expect(_apply(AppInputKind.amount, '1.23', '1.234').text, '1.23');
    });

    test('pegar con miles lo normaliza en vez de cortarlo', () {
      expect(_apply(AppInputKind.amount, '', '1.234,56').text, '1234.56');
      expect(_apply(AppInputKind.amount, '', '1,234.56').text, '1234.56');
    });

    test('el cursor se queda donde se edita', () {
      final v = _apply(AppInputKind.amount, '1234', '12a34', cursor: 3);
      expect(v.text, '1234');
      expect(v.selection.baseOffset, 2);
    });
  });

  group('formatter de RIF conserva el cursor', () {
    test('al insertar a mitad del texto', () {
      final v = _apply(AppInputKind.rif, 'V1234', 'V12x34', cursor: 4);
      expect(v.text, 'V1234');
      expect(v.selection.baseOffset, 3);
    });
  });

  group('nombres con letras de cualquier idioma', () {
    test('acepta João, Müller, ñ y acentos combinados', () {
      for (final ok in [
        'João Silva',
        'Müller',
        'Ñandú Pérez',
        "O'Brien",
        'O\u2019Brien',
        'Jose\u0301 Luis', // é combinada (NFD)
        'Ana-María',
      ]) {
        expect(
          AppInput.validate(AppInputKind.personName, ok),
          isNull,
          reason: ok,
        );
      }
    });

    test('sigue rechazando números y símbolos', () {
      for (final bad in ['Ana2', 'Ana@', '  --  ', 'Ana  ']) {
        // "Ana  " se recorta y es válido; el resto no.
        final r = AppInput.validate(AppInputKind.personName, bad);
        if (bad == 'Ana  ') {
          expect(r, isNull);
        } else {
          expect(r, AppInputMessages.personName, reason: bad);
        }
      }
    });

    test('empresa acepta ( ) / # :', () {
      for (final ok in ['Acme (Vzla)', 'S/A Comercial', 'Torre #5: Norte']) {
        expect(
          AppInput.validate(AppInputKind.companyName, ok),
          isNull,
          reason: ok,
        );
      }
      expect(
        AppInput.validate(AppInputKind.companyName, 'Acme <script>'),
        AppInputMessages.companyName,
      );
    });

    test('los formatters dejan escribir esos caracteres', () {
      expect(_apply(AppInputKind.personName, '', 'João').text, 'João');
      expect(_apply(AppInputKind.companyName, '', 'S/A (X)').text, 'S/A (X)');
      expect(_apply(AppInputKind.personName, '', 'Ana1<>').text, 'Ana');
    });
  });

  group('texto libre', () {
    test('se filtran caracteres de control pero no saltos de línea', () {
      final v = _apply(
        AppInputKind.comments,
        '',
        'hola\u0000\u0007 mundo\nlinea2',
      );
      expect(v.text, 'hola mundo\nlinea2');
    });
  });

  group('búsqueda', () {
    test('solo signos no coincide con todo', () {
      expect(
        matchesClientSearch('-', name: 'Ana', id: 'V123'),
        isFalse,
      );
      expect(
        matchesClientSearch('..', name: 'Ana', id: 'V123'),
        isFalse,
      );
      expect(matchesClientSearch('ana', name: 'Ana', id: 'V123'), isTrue);
      expect(matchesClientSearch('v-123', name: 'Ana', id: 'V123'), isTrue);
    });

    test('acentos combinados se pliegan', () {
      expect(foldSearch('Jose\u0301'), 'jose');
    });

    testWidgets('AppSearchField: debounce, borrar es inmediato y largo máximo',
        (tester) async {
      final seen = <String>[];
      final ctrl = TextEditingController();
      addTearDown(ctrl.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: AppSearchField(controller: ctrl, onChanged: seen.add),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'a');
      await tester.enterText(find.byType(TextField), 'ab');
      expect(seen, isEmpty); // aún dentro del debounce
      await tester.pump(const Duration(milliseconds: 250));
      expect(seen, ['ab']);

      await tester.enterText(find.byType(TextField), '');
      expect(seen, ['ab', '']); // vaciar no espera

      await tester.enterText(find.byType(TextField), 'x' * 200);
      expect(ctrl.text.length, 80);
      await tester.pump(const Duration(milliseconds: 250));
    });
  });
}
