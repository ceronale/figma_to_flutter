import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

const _espOptions = [
  StatusEspChoice(id: 101, label: 'Sin gestionar', idStatus: 1),
  StatusEspChoice(id: 102, label: 'Contactado', idStatus: 1),
  StatusEspChoice(id: 201, label: 'En análisis', idStatus: 2),
  StatusEspChoice(id: 202, label: 'Propuesta', idStatus: 2),
  StatusEspChoice(id: 301, label: 'Cerrado ganado', idStatus: 3),
];

void main() {
  testWidgets('changing Estatus and Guardar keeps idReg and new status',
      (tester) async {
    Opportunity? saved;
    final original = Opportunity(
      campaignDate: '01/11/2026',
      clientName: 'Luis Mercal',
      clientId: 'J-31000111-2',
      product: 'Linea de credito',
      status: OpportunityStatus.prospecto,
      sector: 'Comercio',
      economicGroup: 'G1',
      lastManagementDate: '01/11/2026',
      companyContact: 'Luis',
      comments: 'hi',
      amountAchieved: '100',
      idReg: 5,
      idAccionComerc: 1,
      idStatus: 1,
      idStatusEsp: 101,
    );

    await tester.binding.setSurfaceSize(const Size(1280, 900));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: EditManagementPanel(
            opportunity: original,
            clientOpportunities: [original],
            statusEspOptions: _espOptions,
            accionStatusTernas: const [(1, 101), (2, 201)],
            onSaveIndividual: (o) async {
              saved = o;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Editar gestión'), findsOneWidget);
    expect(find.text('Por Contactar'), findsWidgets);
    expect(find.text('Estatus esp'), findsOneWidget);

    await tester.tap(find.byType(DropdownButton<OpportunityStatus>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('En Proceso').last);
    await tester.pumpAndSettle();

    final guardar = find.widgetWithText(AppPrimaryButton, 'Guardar');
    expect(tester.widget<AppPrimaryButton>(guardar).onPressed, isNotNull);

    await tester.tap(guardar);
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.idReg, 5);
    expect(saved!.idStatus, 1); // raw fields preserved until API responds
    expect(saved!.idStatusEsp, 201); // auto-sync al cambiar estatus
    expect(saved!.status, OpportunityStatus.enAnalisis);
    expect(statusIdFromUiProxy(saved!.status), 2);
  });

  testWidgets('changing only Estatus esp marks dirty and saves esp',
      (tester) async {
    Opportunity? saved;
    final original = Opportunity(
      campaignDate: '01/11/2026',
      clientName: 'Luis Mercal',
      clientId: 'J-31000111-2',
      product: 'Linea de credito',
      status: OpportunityStatus.prospecto,
      sector: 'Comercio',
      economicGroup: 'G1',
      lastManagementDate: '01/11/2026',
      companyContact: 'Luis',
      comments: 'hi',
      amountAchieved: '100',
      idReg: 5,
      idAccionComerc: 1,
      idStatus: 1,
      idStatusEsp: 101,
    );

    await tester.binding.setSurfaceSize(const Size(1280, 900));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: EditManagementPanel(
            opportunity: original,
            clientOpportunities: [original],
            statusEspOptions: _espOptions,
            onSaveIndividual: (o) async {
              saved = o;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contactado').last);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(AppPrimaryButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(saved?.idStatusEsp, 102);
    expect(saved?.status, OpportunityStatus.prospecto);
  });
}

/// Avoid importing app mapper in ui package — mirror expectation.
int statusIdFromUiProxy(OpportunityStatus s) => switch (s) {
      OpportunityStatus.prospecto => 1,
      OpportunityStatus.enAnalisis || OpportunityStatus.negociacion => 2,
      OpportunityStatus.logrado => 3,
      OpportunityStatus.noLogrado => 4,
    };
