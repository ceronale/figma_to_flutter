import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

void main() {
  testWidgets(
    'Agendar masivo: agrupa chips y mantiene calendario + horarios lado a lado',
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

      expect(tester.takeException(), isNull);
      expect(find.text('Clientes seleccionados (6)'), findsOneWidget);
      // Solo 3 chips + agrupador; no los 6 nombres sueltos arriba.
      expect(find.text('+3 más'), findsOneWidget);
      expect(find.widgetWithText(InputChip, 'Grupo Prueba 1'), findsOneWidget);
      expect(find.widgetWithText(InputChip, 'Grupo Prueba 4'), findsNothing);

      final calendar = find.byType(AppMonthCalendar);
      expect(calendar, findsOneWidget);
      // Día visible y panel de horas a la derecha (no vacío).
      expect(find.text('31'), findsOneWidget);
      expect(find.textContaining('diciembre'), findsWidgets);

      await tester.tap(find.text('+3 más'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(InputChip, 'Grupo Prueba 4'), findsOneWidget);
      expect(find.text('Ocultar lista'), findsOneWidget);
    },
  );
}
