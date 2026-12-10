import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';
import 'support/status_samples.dart';

void main() {
  group('AppSortState.forColumn', () {
    test('ciclo none → asc → desc → none', () {
      var s = const AppSortState();
      s = s.forColumn('client');
      expect(s.columnId, 'client');
      expect(s.direction, AppSortDirection.asc);

      s = s.forColumn('client');
      expect(s.direction, AppSortDirection.desc);

      s = s.forColumn('client');
      expect(s.isActive, isFalse);

      s = s.forColumn('product');
      expect(s.columnId, 'product');
      expect(s.direction, AppSortDirection.asc);
    });
  });

  group('stableSorted', () {
    test('conserva orden relativo en empates', () {
      final rows = ['b1', 'a1', 'b2', 'a2'];
      final sorted = stableSorted(
        rows,
        (a, b) => a[0].compareTo(b[0]),
      );
      expect(sorted, ['a1', 'a2', 'b1', 'b2']);
    });

    test('descending invierte sin romper estabilidad', () {
      final rows = ['a1', 'b1', 'a2'];
      final sorted = stableSorted(
        rows,
        (a, b) => a[0].compareTo(b[0]),
        descending: true,
      );
      expect(sorted, ['b1', 'a1', 'a2']);
    });
  });

  testWidgets(
      'OpportunityTable: tap Cliente cicla sort y reordena vía callback',
      (tester) async {
    var sort = const AppSortState();
    final base = [
      Opportunity(
        campaignDate: '01/01/2026',
        clientName: 'Zeta',
        clientId: '1',
        product: 'P',
        status: TestStatus.porContactar,
        sector: 'S',
        economicGroup: 'G',
        lastManagementDate: '01/01/2026',
      ),
      Opportunity(
        campaignDate: '01/01/2026',
        clientName: 'Alpha',
        clientId: '2',
        product: 'P',
        status: TestStatus.porContactar,
        sector: 'S',
        economicGroup: 'G',
        lastManagementDate: '01/01/2026',
      ),
    ];

    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              final rows = sortOpportunities(base, sort);
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: 1200,
                  child: OpportunityTable(
                    rows: rows,
                    sort: sort,
                    onSortChanged: (s) => setState(() => sort = s),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Orden inicial: Zeta, Alpha
    expect(
      tester.getTopLeft(find.text('Zeta').first).dy <
          tester.getTopLeft(find.text('Alpha').first).dy,
      isTrue,
    );

    await tester.tap(find.text('Cliente'));
    await tester.pumpAndSettle();
    expect(sort.direction, AppSortDirection.asc);
    expect(
      tester.getTopLeft(find.text('Alpha').first).dy <
          tester.getTopLeft(find.text('Zeta').first).dy,
      isTrue,
    );

    await tester.tap(find.text('Cliente'));
    await tester.pumpAndSettle();
    expect(sort.direction, AppSortDirection.desc);

    await tester.tap(find.text('Cliente'));
    await tester.pumpAndSettle();
    expect(sort.isActive, isFalse);
  });

  testWidgets('FunnelTable: total queda al final tras ordenar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: FunnelTable(
            columns: [
              FunnelColumn(id: 1, label: 'Estatus A'),
              FunnelColumn(id: 2, label: 'Estatus B'),
            ],
            rows: [
              FunnelRow(action: 'Zebra', counts: {1: 1, 2: 2}),
              FunnelRow(action: 'Alpha', counts: {1: 9, 2: 8}),
              FunnelRow(
                action: 'Total',
                counts: {1: 10, 2: 10},
                isTotal: true,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Acción Comercial'));
    await tester.pumpAndSettle();

    final alphaY = tester.getTopLeft(find.text('Alpha')).dy;
    final zebraY = tester.getTopLeft(find.text('Zebra')).dy;
    final totalY = tester.getTopLeft(find.text('Total')).dy;
    expect(alphaY < zebraY, isTrue);
    expect(totalY > zebraY, isTrue);
  });

  testWidgets('CrmShell: hamburger colapsa sidebar en desktop', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const CrmShell(
          selected: CrmNavItem.negociosActivos,
          body: Text('BODY'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Negocios activos'), findsOneWidget);
    expect(find.byTooltip('Ocultar menú (pantalla completa)'), findsOneWidget);

    await tester.tap(find.byTooltip('Ocultar menú (pantalla completa)'));
    await tester.pumpAndSettle();

    expect(find.text('Negocios activos'), findsNothing);
    expect(find.byTooltip('Mostrar menú'), findsOneWidget);
    expect(find.text('BODY'), findsOneWidget);
  });
}
