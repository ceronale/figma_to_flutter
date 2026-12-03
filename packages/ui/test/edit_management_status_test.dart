import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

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
      idStatusEsp: 1,
    );

    await tester.binding.setSurfaceSize(const Size(1280, 900));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: EditManagementPanel(
            opportunity: original,
            clientOpportunities: [original],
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
    expect(saved!.idStatusEsp, 1);
    expect(saved!.status, OpportunityStatus.enAnalisis);
    expect(statusIdFromUiProxy(saved!.status), 2);
  });
}

/// Avoid importing app mapper in ui package — mirror expectation.
int statusIdFromUiProxy(OpportunityStatus s) => switch (s) {
      OpportunityStatus.prospecto => 1,
      OpportunityStatus.enAnalisis || OpportunityStatus.negociacion => 2,
      OpportunityStatus.logrado => 3,
      OpportunityStatus.noLogrado => 4,
    };
