import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

void main() {
  testWidgets(
    'Agendar masivo: Ver lista abre popover sin cambiar tamaño del calendario',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final prospects = [
        for (var i = 1; i <= 6; i++)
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

      for (var i = 1; i <= 6; i++) {
        final tile = find.text('Grupo Prueba $i').first;
        await tester.ensureVisible(tile);
        await tester.tap(tile);
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(find.textContaining('y 4 más'), findsOneWidget);
      expect(find.text('Ver lista'), findsOneWidget);
      final before = tester.getSize(find.byType(AppMonthCalendar));

      await tester.tap(find.text('Ver lista'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Ocultar lista'), findsOneWidget);
      expect(find.text('Selección (6)'), findsOneWidget);
      // En el menú están todos; el calendario no cambia de tamaño.
      expect(find.text('Grupo Prueba 6'), findsWidgets);
      final after = tester.getSize(find.byType(AppMonthCalendar));
      expect(after.height, before.height);
      expect(after.width, before.width);
    },
  );
}
