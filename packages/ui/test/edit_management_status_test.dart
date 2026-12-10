import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';
import 'support/status_samples.dart';

const _espOptions = [
  StatusEspChoice(id: 101, label: 'No aplica', idStatus: 1),
  StatusEspChoice(id: 401, label: 'Agendado por visitar', idStatus: 4),
  StatusEspChoice(id: 405, label: 'Contactado', idStatus: 4),
  StatusEspChoice(id: 507, label: 'En proceso', idStatus: 5),
  StatusEspChoice(id: 701, label: 'No aplica', idStatus: 7),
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
      status: TestStatus.captacion,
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
            statusOptions: TestStatus.all,
            statusTernas: const [
              StatusTerna(idAccionComerc: 1, idStatus: 4, idStatusEsp: 401),
              StatusTerna(idAccionComerc: 1, idStatus: 5, idStatusEsp: 507),
            ],
            now: DateTime(2026, 12, 10, 8),
            onSaveIndividual: (o, _) async {
              saved = o;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Editar gestión'), findsOneWidget);
    expect(find.text('Captación'), findsWidgets);
    expect(find.text('Estatus esp'), findsOneWidget);

    await tester.tap(find.byType(DropdownButton<OpportunityStatus>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Análisis').last);
    await tester.pumpAndSettle();

    // El esp se sincroniza a "Agendado por visitar": pide fecha y hora.
    expect(find.text('Agendar visita'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<DateTime>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('de diciembre de').at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<int>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('10:00').last);
    await tester.pumpAndSettle();

    final guardar = find.widgetWithText(AppPrimaryButton, 'Guardar');
    expect(tester.widget<AppPrimaryButton>(guardar).onPressed, isNotNull);

    await tester.tap(guardar);
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.idReg, 5);
    expect(saved!.idStatus, 1); // raw fields preserved until API responds
    expect(saved!.idStatusEsp, 401); // auto-sync al cambiar estatus
    expect(saved!.status, TestStatus.analisis);
    expect(saved!.status.id, 4);
  });

  testWidgets('Estatus y esp se limitan a lo que permite la acción (ternas)',
      (tester) async {
    final original = Opportunity(
      campaignDate: '01/11/2026',
      clientName: 'Luis Mercal',
      clientId: 'J-31000111-2',
      product: 'Linea de credito',
      status: TestStatus.analisis,
      sector: 'Comercio',
      economicGroup: 'G1',
      lastManagementDate: '01/11/2026',
      idReg: 5,
      idAccionComerc: 1,
      idStatus: 4,
      idStatusEsp: 401,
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
            // La acción solo permite Análisis/401 aunque el grupo tenga 401 y 405.
            statusOptions: TestStatus.all,
            statusTernas: const [
              StatusTerna(idAccionComerc: 1, idStatus: 4, idStatusEsp: 401),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    expect(find.text('Agendado por visitar'), findsWidgets);
    // 405 existe en el grupo pero la acción no lo permite.
    expect(find.text('Contactado'), findsNothing);
    // Esp de otros estatus tampoco aparecen.
    expect(find.text('En proceso'), findsNothing);

    // Estatus: solo los que la acción permite (Análisis), no los 7.
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<OpportunityStatus>));
    await tester.pumpAndSettle();
    expect(find.text('Captación'), findsNothing);
    expect(find.text('Negocio logrado'), findsNothing);
  });

  testWidgets('changing only Estatus esp marks dirty and saves esp',
      (tester) async {
    Opportunity? saved;
    final original = Opportunity(
      campaignDate: '01/11/2026',
      clientName: 'Luis Mercal',
      clientId: 'J-31000111-2',
      product: 'Linea de credito',
      status: TestStatus.analisis,
      sector: 'Comercio',
      economicGroup: 'G1',
      lastManagementDate: '01/11/2026',
      companyContact: 'Luis',
      comments: 'hi',
      amountAchieved: '100',
      idReg: 5,
      idAccionComerc: 1,
      idStatus: 4,
      idStatusEsp: 401,
    );

    await tester.binding.setSurfaceSize(const Size(1280, 900));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: EditManagementPanel(
            opportunity: original,
            clientOpportunities: [original],
            statusOptions: TestStatus.all,
            statusEspOptions: _espOptions,
            onSaveIndividual: (o, _) async {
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

    expect(saved?.idStatusEsp, 405);
    expect(saved?.status, TestStatus.analisis);
  });
  testWidgets('estatus y esp salen solo del catálogo recibido (BD)',
      (tester) async {
    const nuevo = OpportunityStatus(id: 99, label: 'Estatus inventado en BD');
    final original = Opportunity(
      campaignDate: '01/11/2026',
      clientName: 'Luis Mercal',
      clientId: 'J-31000111-2',
      product: 'Linea de credito',
      status: nuevo,
      sector: 'Comercio',
      economicGroup: 'G1',
      lastManagementDate: '01/11/2026',
      idReg: 5,
      idAccionComerc: 1,
      idStatus: 99,
      idStatusEsp: 9901,
    );

    await tester.binding.setSurfaceSize(const Size(1280, 900));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: EditManagementPanel(
            opportunity: original,
            clientOpportunities: [original],
            statusOptions: const [nuevo, TestStatus.analisis],
            statusEspOptions: const [
              StatusEspChoice(id: 9901, label: 'Esp de BD', idStatus: 99),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Estatus inventado en BD'), findsWidgets);
    expect(find.text('Esp de BD'), findsWidgets);
    // Ningún estatus fuera del catálogo recibido.
    await tester.tap(find.byType(DropdownButton<OpportunityStatus>));
    await tester.pumpAndSettle();
    expect(find.text('Captación'), findsNothing);
    expect(find.text('Negocio logrado'), findsNothing);
  });

  testWidgets('gestión sin esp en BD: guardar un comentario no inventa esp',
      (tester) async {
    Opportunity? saved;
    final original = Opportunity(
      campaignDate: '01/11/2026',
      clientName: 'Luis Mercal',
      clientId: 'J-31000111-2',
      product: 'Linea de credito',
      status: TestStatus.captacion,
      sector: 'Comercio',
      economicGroup: 'G1',
      lastManagementDate: '01/11/2026',
      companyContact: 'Luis',
      comments: 'hi',
      amountAchieved: '100',
      idReg: 5,
      idAccionComerc: 1,
      idStatus: 1,
    );

    await tester.binding.setSurfaceSize(const Size(1280, 900));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: EditManagementPanel(
            opportunity: original,
            clientOpportunities: [original],
            statusOptions: TestStatus.all,
            statusEspOptions: const [
              StatusEspChoice(id: 101, label: 'No aplica', idStatus: 1),
            ],
            onSaveIndividual: (o, _) async {
              saved = o;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final comentarios = find.widgetWithText(TextField, 'hi');
    await tester.enterText(comentarios, 'nuevo comentario');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppPrimaryButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(saved?.comments, 'nuevo comentario');
    expect(saved?.idStatusEsp, isNull);
  });}
