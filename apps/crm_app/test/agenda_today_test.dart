import 'package:crm_app/features/agenda/agenda_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('Agenda abre en el día actual aunque haya citas en otro día',
      (tester) async {
    final today = DateTime(2026, 12, 4);
    final otherDay = DateTime(2026, 11, 18, 10, 30);

    await tester.pumpWidget(
      MaterialApp(
        home: withDependencies(
          fakeDependencies(
            agenda: FakeAgenda(
              events: [
                AgendaEvent(
                  id: 'v1',
                  start: otherDay,
                  end: otherDay.add(const Duration(hours: 1)),
                  clientName: 'Grupo Prueba',
                  topic: 'Visita',
                ),
              ],
            ),
          ),
          Scaffold(body: AgendaPage(now: today)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Panel "Citas del día" debe mostrar el día de hoy, no Nov 18.
    expect(find.textContaining('4 de diciembre de 2026'), findsOneWidget);
    expect(find.text('Sin citas'), findsWidgets);
    expect(find.textContaining('18 de noviembre'), findsNothing);
  });

  testWidgets('Citas del día solo lista las del día seleccionado',
      (tester) async {
    final today = DateTime(2026, 12, 4);
    await tester.pumpWidget(
      MaterialApp(
        home: withDependencies(
          fakeDependencies(
            agenda: FakeAgenda(
              events: [
                AgendaEvent(
                  id: 'v1',
                  start: DateTime(2026, 12, 4, 9),
                  end: DateTime(2026, 12, 4, 10),
                  clientName: 'Cliente Hoy',
                  topic: 'Visita',
                ),
                AgendaEvent(
                  id: 'v2',
                  start: DateTime(2026, 12, 5, 11),
                  end: DateTime(2026, 12, 5, 12),
                  clientName: 'Cliente Mañana',
                  topic: 'Visita',
                ),
              ],
            ),
          ),
          Scaffold(body: AgendaPage(now: today)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cliente Hoy'), findsWidgets);
    expect(find.text('Cliente Mañana'), findsNothing);
  });
}
