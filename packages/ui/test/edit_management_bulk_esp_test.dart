import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

import 'support/status_samples.dart';

const _esp = [
  StatusEspChoice(id: 101, label: 'Por asignar', idStatus: 1),
  StatusEspChoice(id: 401, label: 'Agendado por visitar', idStatus: 4),
  StatusEspChoice(id: 405, label: 'Contactado', idStatus: 4),
  StatusEspChoice(id: 506, label: 'Interesado', idStatus: 5),
  StatusEspChoice(id: 507, label: 'En proceso', idStatus: 5),
];

Opportunity _o(int idReg, String product, int idAccion,
        {required OpportunityStatus status, int? esp, String label = ''}) =>
    Opportunity(
      campaignDate: '01/11/2026',
      clientName: 'Luis Mercal',
      clientId: 'J-31000111-2',
      product: product,
      status: status,
      sector: 'Comercio',
      economicGroup: 'G1',
      lastManagementDate: '01/11/2026',
      idReg: idReg,
      idAccionComerc: idAccion,
      idStatus: status.id,
      idStatusEsp: esp,
      statusEspLabel: label,
    );

Future<void> _open(
  WidgetTester tester,
  List<Opportunity> rows, {
  List<StatusTerna> ternas = const [],
  required void Function(List<Opportunity>) onSave,
}) async {
  await tester.binding.setSurfaceSize(const Size(1280, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: EditManagementPanel(
          opportunity: rows.first,
          clientOpportunities: rows,
          statusOptions: TestStatus.all,
          statusEspOptions: _esp,
          statusTernas: ternas,
          onSaveBulk: (r) async => onSave(r),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Gestión masiva'));
  await tester.pumpAndSettle();
}

/// Abre el editor individual de la acción [i] (botón Personalizar).
Future<void> _openRow(WidgetTester tester, [int i = 0]) async {
  await tester.tap(find.text('Personalizar').at(i));
  await tester.pumpAndSettle();
}

/// Baja el contenido del modal hasta que [finder] se construya y sea visible.
Future<void> _reveal(WidgetTester tester, Finder finder) => tester.scrollUntilVisible(
      finder,
      80,
      scrollable: find.byType(Scrollable).last,
    );

Finder _espSelect(int i) => find.byType(DropdownButton<int>).at(i);

void main() {
  final rows = [
    _o(1, 'Crédito', 1,
        status: TestStatus.analisis, esp: 401, label: 'Agendado por visitar'),
    _o(2, 'Cuenta', 2,
        status: TestStatus.negociacion, esp: 506, label: 'Interesado'),
  ];

  testWidgets('cada acción muestra Estatus y Estatus esp', (tester) async {
    final semantics = tester.ensureSemantics();

    await _open(tester, rows, onSave: (_) {});
    await _openRow(tester, 0);

    expect(find.bySemanticsLabel(RegExp('Estatus · Crédito')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Estatus esp · Crédito')), findsOneWidget);
    expect(find.text('Estatus esp'), findsOneWidget);
    semantics.dispose();
    // La fila abierta + el "para todas".
    expect(find.byType(DropdownButton<int>), findsNWidgets(2));
    await _reveal(tester, find.text('Interesado'));
    expect(find.text('Interesado'), findsOneWidget);
    expect(find.text('Agendado por visitar'), findsWidgets);
  });

  testWidgets('las acciones muestran resumen y solo se editan al personalizar',
      (tester) async {
    await _open(tester, rows, onSave: (_) {});

    // Resumen visible, selectores individuales ocultos.
    expect(find.text('Crédito'), findsOneWidget);
    expect(find.text('Cuenta'), findsOneWidget);
    expect(find.text('Personalizar'), findsNWidgets(2));
    expect(find.byType(DropdownButton<int>), findsOneWidget); // solo "para todas"

    await tester.tap(find.text('Personalizar').first);
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButton<int>), findsNWidgets(2));
    expect(find.text('Listo'), findsOneWidget);

    // Abrir otra cierra la anterior.
    await _reveal(tester, find.text('Personalizar'));
    await tester.tap(find.text('Personalizar').first);
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButton<int>), findsNWidgets(2));
    expect(find.text('Listo'), findsOneWidget);

    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButton<int>), findsOneWidget);
  });

  testWidgets('cambiar solo el esp de una fila lo guarda con su label',
      (tester) async {
    List<Opportunity>? saved;
    await _open(tester, rows, onSave: (r) => saved = r);
    await _openRow(tester);

    // Índice 0 = "para todas" (deshabilitado); fila 1 = índice 1.
    await tester.tap(_espSelect(1));
    await tester.pumpAndSettle();
    // Solo opciones del estatus Análisis.
    expect(find.text('En proceso'), findsNothing);
    await tester.tap(find.text('Contactado').last);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(AppPrimaryButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved![0].idStatusEsp, 405);
    expect(saved![0].statusEspLabel, 'Contactado');
    expect(saved![0].status, TestStatus.analisis);
    // La otra fila no cambia.
    expect(saved![1].idStatusEsp, 506);
  });

  testWidgets('cambiar el estatus de una fila ajusta su esp al grupo nuevo',
      (tester) async {
    List<Opportunity>? saved;
    await _open(tester, rows, onSave: (r) => saved = r);
    await _openRow(tester);

    await tester.tap(find.byType(DropdownButton<OpportunityStatus>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Negociación').last);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(AppPrimaryButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(saved![0].status, TestStatus.negociacion);
    expect(saved![0].idStatusEsp, 506); // primero del grupo 5
    expect(saved![0].statusEspLabel, 'Interesado');
  });

  testWidgets('aplicar a todas con estatus y esp', (tester) async {
    List<Opportunity>? saved;
    await _open(tester, rows, onSave: (r) => saved = r);

    // Esp para todas deshabilitado hasta elegir estatus.
    expect(find.text('Elige un estatus'), findsOneWidget);

    await tester.tap(find.byType(DropdownButton<OpportunityStatus>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Negociación').last);
    await tester.pumpAndSettle();

    await tester.tap(_espSelect(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('En proceso').last);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(AppSecondaryButton, 'Aplicar a todas'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppPrimaryButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(saved!.map((o) => o.status), everyElement(TestStatus.negociacion));
    expect(saved!.map((o) => o.idStatusEsp), [507, 507]);
    expect(saved!.map((o) => o.statusEspLabel), everyElement('En proceso'));
  });

  testWidgets('aplicar a todas solo ofrece el esp común a todas las acciones',
      (tester) async {
    await _open(
      tester,
      [
        _o(1, 'Crédito', 1, status: TestStatus.analisis),
        _o(2, 'Cuenta', 2, status: TestStatus.analisis),
      ],
      // Acción 1 solo permite 507; acción 2 permite 506 y 507.
      ternas: const [
        StatusTerna(idAccionComerc: 1, idStatus: 5, idStatusEsp: 507),
        StatusTerna(idAccionComerc: 2, idStatus: 5, idStatusEsp: 506),
        StatusTerna(idAccionComerc: 2, idStatus: 5, idStatusEsp: 507),
      ],
      onSave: (_) {},
    );

    await tester.tap(find.byType(DropdownButton<OpportunityStatus>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Negociación').last);
    await tester.pumpAndSettle();
    await tester.tap(_espSelect(0));
    await tester.pumpAndSettle();

    expect(find.text('En proceso'), findsWidgets);
    expect(find.text('Interesado'), findsNothing);
  });
}
