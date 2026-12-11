import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

Widget _wrap(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: SizedBox(width: 300, child: child))));

void main() {
  testWidgets('valor que no está en la lista no revienta: muestra el hint',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppSelectField<String>(
          label: 'Estatus',
          value: 'inexistente',
          items: [DropdownMenuItem(value: 'a', child: Text('A'))],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Selecciona...'), findsOneWidget);
  });

  testWidgets('opciones repetidas no revientan', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppSelectField<String>(
          label: 'Estatus',
          value: 'a',
          items: [
            DropdownMenuItem(value: 'a', child: Text('A')),
            DropdownMenuItem(value: 'a', child: Text('A bis')),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('A'), findsWidgets);
  });
}