import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

void main() {
  testWidgets(
    'Agendar masivo: sin bloque de seleccionados; calendario + horarios',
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
      expect(find.textContaining('Clientes seleccionados'), findsNothing);
      expect(find.text('Ver lista'), findsNothing);
      expect(find.text('Agendar visitas'), findsOneWidget);
      expect(find.text('Limpiar selección'), findsOneWidget);
      expect(find.byType(AppMonthCalendar), findsOneWidget);
      expect(find.text('31'), findsOneWidget);
      // Los seleccionados aparecen como tarjetas de hora, no como chips.
      expect(find.text('Hora'), findsWidgets);
    },
  );
}
