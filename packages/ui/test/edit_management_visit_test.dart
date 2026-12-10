import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

import 'support/status_samples.dart';

const _esp = [
  StatusEspChoice(id: 401, label: 'Agendado por visitar', idStatus: 4),
  StatusEspChoice(id: 405, label: 'Contactado', idStatus: 4),
];

Opportunity _row({int? esp}) => Opportunity(
      campaignDate: '01/11/2026',
      clientName: 'Luis Mercal',
      clientId: 'J-31000111-2',
      product: 'Linea de credito',
      status: TestStatus.analisis,
      sector: 'Comercio',
      economicGroup: 'G1',
      lastManagementDate: '01/11/2026',
      companyContact: 'Luis',
      idReg: 5,
      idAccionComerc: 1,
      idStatus: 4,
      idStatusEsp: esp,
    );

final _today = DateTime(2026, 12, 10, 9, 30);

Future<void> _open(
  WidgetTester tester,
  Opportunity row, {
  List<DateTime> booked = const [],
  void Function(Opportunity, VisitSchedule?)? onSave,
}) async {
  await tester.binding.setSurfaceSize(const Size(1280, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: EditManagementPanel(
          opportunity: row,
          clientOpportunities: [row],
          statusOptions: TestStatus.all,
          statusEspOptions: _esp,
          now: _today,
          visitBookedSlots: booked,
          onSaveIndividual: (o, v) async => onSave?.call(o, v),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pickEsp(WidgetTester tester, String label) async {
  await tester.tap(find.byType(DropdownButton<int>).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _pickDay(WidgetTester tester, DateTime day) async {
  await tester.tap(find.byType(DropdownButton<DateTime>));
  await tester.pumpAndSettle();
  await tester.tap(find.text(AgendaDate.longDate(day)).last);
  await tester.pumpAndSettle();
}

Future<void> _pickHour(WidgetTester tester, String label) async {
  await tester.tap(find.byType(DropdownButton<int>).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('los campos de visita solo salen al pasar a Agendado por visitar',
      (tester) async {
    await _open(tester, _row(esp: 405));
    expect(find.text('Agendar visita'), findsNothing);

    await _pickEsp(tester, 'Agendado por visitar');
    expect(find.text('Agendar visita'), findsOneWidget);
    expect(find.text('Fecha de la visita'), findsOneWidget);
    expect(find.text('Hora'), findsOneWidget);

    await _pickEsp(tester, 'Contactado');
    expect(find.text('Agendar visita'), findsNothing);
  });

  testWidgets('si ya estaba agendado no vuelve a pedir la visita',
      (tester) async {
    await _open(tester, _row(esp: 401));
    expect(find.text('Agendar visita'), findsNothing);
  });

  testWidgets('no guarda sin fecha y hora', (tester) async {
    var calls = 0;
    await _open(tester, _row(esp: 405), onSave: (_, __) => calls++);
    await _pickEsp(tester, 'Agendado por visitar');

    await tester.tap(find.widgetWithText(AppPrimaryButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(calls, 0);
    expect(find.text('Elige la fecha de la visita'), findsOneWidget);
  });

  testWidgets('guarda con la fecha y hora elegidas', (tester) async {
    Opportunity? saved;
    VisitSchedule? visit;
    await _open(
      tester,
      _row(esp: 405),
      onSave: (o, v) {
        saved = o;
        visit = v;
      },
    );
    await _pickEsp(tester, 'Agendado por visitar');
    await _pickDay(tester, DateTime(2026, 12, 11));
    await _pickHour(tester, '14:00');

    await tester.tap(find.widgetWithText(AppPrimaryButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(saved!.idStatusEsp, 401);
    expect(visit!.start, DateTime(2026, 12, 11, 14));
  });

  testWidgets('las horas ocupadas y las ya pasadas hoy no se pueden elegir',
      (tester) async {
    await _open(
      tester,
      _row(esp: 405),
      booked: [DateTime(2026, 12, 10, 12), DateTime(2026, 12, 11, 15)],
    );
    await _pickEsp(tester, 'Agendado por visitar');

    // Hoy (10-dic, son las 9:30): 08:00 y 09:00 ya pasaron, 12:00 está ocupada.
    await _pickDay(tester, DateTime(2026, 12, 10));
    await tester.tap(find.byType(DropdownButton<int>).last);
    await tester.pumpAndSettle();
    expect(find.text('08:00 · no disponible'), findsOneWidget);
    expect(find.text('09:00 · no disponible'), findsOneWidget);
    expect(find.text('12:00 · no disponible'), findsOneWidget);
    expect(find.text('10:00'), findsOneWidget);
  });
}