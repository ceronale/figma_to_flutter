import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

Widget _app(Future<AddProspectClientHint?> Function(String) lookup) =>
    MaterialApp(
      home: Scaffold(body: AddProspectModal(onLookupClient: lookup)),
    );

String _name(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text;

void main() {
  testWidgets('RIF válido busca el cliente solo y completa el nombre',
      (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(
      _app((id) async {
        calls.add(id);
        return const AddProspectClientHint(
          clientId: 'J301112223',
          clientName: 'Alimentos del Centro C.A.',
          exists: true,
        );
      }),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'j301112223');
    // Antes del debounce no consulta.
    await tester.pump(const Duration(milliseconds: 200));
    expect(calls, isEmpty);

    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(calls, ['J301112223']);
    expect(_name(tester), 'Alimentos del Centro C.A.');
    expect(find.textContaining('Cliente encontrado'), findsOneWidget);
  });

  testWidgets('cliente no encontrado: avisa y deja el nombre libre',
      (tester) async {
    await tester.pumpWidget(_app((_) async => null));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'V12345678');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.textContaining('Cliente nuevo'), findsOneWidget);
    expect(_name(tester), isEmpty);
  });

  testWidgets('cambiar el RIF limpia el nombre autocompletado',
      (tester) async {
    await tester.pumpWidget(
      _app((id) async => id == 'J301112223'
          ? const AddProspectClientHint(
              clientId: 'J301112223',
              clientName: 'Alimentos del Centro C.A.',
              exists: true,
            )
          : null),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'J301112223');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    expect(_name(tester), 'Alimentos del Centro C.A.');

    await tester.enterText(find.byType(TextField).first, 'V12345678');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    expect(_name(tester), isEmpty);
    expect(find.textContaining('Cliente nuevo'), findsOneWidget);
  });

  bool nameReadOnly(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField).at(1)).readOnly;

  testWidgets('cliente existente: el nombre queda bloqueado', (tester) async {
    await tester.pumpWidget(
      _app(
        (_) async => const AddProspectClientHint(
          clientId: 'J301112223',
          clientName: 'Alimentos del Centro C.A.',
          exists: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Aunque ya haya algo escrito, manda el nombre oficial de la cartera.
    await tester.enterText(find.byType(TextField).at(1), 'Mi nombre');
    await tester.enterText(find.byType(TextField).first, 'J301112223');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(_name(tester), 'Alimentos del Centro C.A.');
    expect(nameReadOnly(tester), isTrue);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
  });

  testWidgets('al cambiar el RIF el nombre se desbloquea', (tester) async {
    await tester.pumpWidget(
      _app((id) async => id == 'J301112223'
          ? const AddProspectClientHint(
              clientId: 'J301112223',
              clientName: 'Alimentos del Centro C.A.',
              exists: true,
            )
          : null),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'J301112223');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    expect(nameReadOnly(tester), isTrue);

    await tester.enterText(find.byType(TextField).first, 'V12345678');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    expect(nameReadOnly(tester), isFalse);
    expect(_name(tester), isEmpty);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
  });

  testWidgets('cliente nuevo: el nombre sigue editable', (tester) async {
    await tester.pumpWidget(_app((_) async => null));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'V12345678');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), 'Mi nombre');

    expect(nameReadOnly(tester), isFalse);
    expect(_name(tester), 'Mi nombre');
  });

  testWidgets('si la consulta lanza, no queda "validando" para siempre',
      (tester) async {
    await tester.pumpWidget(
      _app((_) async => throw StateError('boom')),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'V12345678');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.textContaining('No se pudo validar'), findsOneWidget);
    expect(_name(tester), isEmpty);
  });}
