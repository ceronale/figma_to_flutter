import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

void main() {
  testWidgets(
    'Agendar masivo: calendario mantiene marco fijo con muchos clientes',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final prospects = [
        for (var i = 1; i <= 10; i++)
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

      for (var i = 1; i <= 10; i++) {
        final tile = find.text('Grupo Prueba $i').first;
        await tester.ensureVisible(tile);
        await tester.tap(tile);
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      final calendar = find.byType(AppMonthCalendar);
      expect(calendar, findsOneWidget);
      final size = tester.getSize(calendar);
      expect(size.width, 300);
      expect(size.height, 340);

      // Día del mes visible (no recortado).
      expect(find.text('31'), findsOneWidget);
    },
  );
}
