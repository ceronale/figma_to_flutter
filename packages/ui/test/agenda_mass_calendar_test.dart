import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

void main() {
  testWidgets(
    'Agendar masivo: +N más no cambia la altura del calendario',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final prospects = [
        for (var i = 1; i <= 8; i++)
          AgendaProspect(
            id: 'g$i',
            name: 'Grupo Prueba $i',
            rif: 'g$i',
            lastManagementDate: '',
            status: AgendaProspectStatus.sinAgendar,
          ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AgendaMassSchedule(
              prospects: prospects,
              events: const [],
              today: DateTime(2026, 12, 4),
              onSave: (_, __, ___) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (var i = 1; i <= 8; i++) {
        final tile = find.text('Grupo Prueba $i').first;
        await tester.ensureVisible(tile);
        await tester.tap(tile);
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(find.text('+5 más'), findsOneWidget);
      final before = tester.getSize(find.byType(AppMonthCalendar));

      await tester.tap(find.text('+5 más'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      // Chip "Ocultar" al final de la fila horizontal (puede estar offscreen).
      final hide = find.text('Ocultar');
      expect(hide, findsOneWidget);
      await tester.ensureVisible(hide);
      await tester.pumpAndSettle();
      expect(find.text('Ocultar lista'), findsNothing);
      final after = tester.getSize(find.byType(AppMonthCalendar));
      expect(after.height, before.height);
      expect(after.width, before.width);
      expect(find.text('31'), findsOneWidget);
    },
  );
}
