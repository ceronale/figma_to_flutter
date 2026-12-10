import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

import 'support/status_samples.dart';

Opportunity _row(String client, {String esp = '', int? idEsp}) => Opportunity(
      campaignDate: '01/11/2026',
      clientName: client,
      clientId: 'J-1',
      product: 'Linea de credito',
      status: TestStatus.analisis,
      sector: 'Comercio',
      economicGroup: 'G1',
      lastManagementDate: '01/11/2026',
      idStatusEsp: idEsp,
      statusEspLabel: esp,
    );

Future<void> _pump(WidgetTester tester, List<Opportunity> rows,
    {AppSortState sort = const AppSortState()}) async {
  await tester.binding.setSurfaceSize(const Size(1600, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: OpportunityTable(rows: rows, sort: sort)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('la tabla muestra Estatus esp junto a Estatus', (tester) async {
    await _pump(tester, [
      _row('Ana', esp: 'Agendado por visitar', idEsp: 401),
      _row('Luis'),
    ]);

    expect(find.text('Estatus esp'), findsOneWidget);
    expect(find.text('Agendado por visitar'), findsOneWidget);
    // Sin esp en BD: guion, no un valor inventado.
    expect(find.text('—'), findsOneWidget);

    final estatus = tester.getTopLeft(find.text('Estatus'));
    final esp = tester.getTopLeft(find.text('Estatus esp'));
    final sector = tester.getTopLeft(find.text('Sector'));
    expect(esp.dx, greaterThan(estatus.dx));
    expect(esp.dx, lessThan(sector.dx));
  });

  test('ordenar por Estatus esp compara el label', () {
    final rows = [
      _row('A', esp: 'Interesado'),
      _row('B', esp: 'Agendado por visitar'),
      _row('C', esp: 'Contactado'),
    ];
    final sorted = sortOpportunities(
      rows,
      const AppSortState(
        columnId: OpportunitySortColumns.statusEsp,
        direction: AppSortDirection.asc,
      ),
    );
    expect(sorted.map((o) => o.clientName), ['B', 'C', 'A']);
  });
}
