import 'package:crm_app/core/feedback/feedback_sink.dart';
import 'package:crm_app/features/negocios_activos/negocios_activos_page.dart';
import 'package:crm_api/crm_api.dart';
import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

import 'fixtures/opportunities_fixture.dart';
import 'support/fakes.dart';

void main() {
  late AppFeedbackController controller;
  late FakeOportunidades source;

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1920, 1080));
    controller = AppFeedbackController();
    addTearDown(controller.dispose);
    source = FakeOportunidades(opportunitiesFixture);
    final deps = fakeDependencies(
      oportunidades: source,
      catalog: const FakeCatalog(
        accionLabels: ['Captar'],
        tipoContactoLabels: ['Visita'],
      ),
      feedback: ControllerFeedbackSink(controller),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) =>
            AppFeedbackHost(controller: controller, child: child!),
        home: withDependencies(
          deps,
          const Scaffold(body: NegociosActivosPage(embedded: true)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fillAndSubmit(WidgetTester tester) async {
    await tester.tap(find.text('Añadir Prospecto'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Cédula-RIF'), 'V12345678');
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nombre del Cliente'), 'Cliente Flujo C.A.');
    await tester.pumpAndSettle();

    // Los selects se fijan por su callback: la mecánica del menú ya la cubre ui.
    final selects = find.byType(AppSelectField<String>);
    tester.widget<AppSelectField<String>>(selects.at(0)).onChanged!('Visita');
    await tester.pump();
    tester.widget<AppSelectField<String>>(selects.at(1)).onChanged!('Captar');
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, 'Nombre de Contacto'), 'Ana');

    await tester.tap(find.widgetWithText(AppPrimaryButton, 'Añadir Prospecto').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('crear prospecto cierra el modal y muestra el toast de éxito',
      (tester) async {
    await pumpPage(tester);
    await fillAndSubmit(tester);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Prospecto creado'), findsOneWidget);
    expect(find.textContaining('Cliente Flujo C.A.'), findsWidgets);
    expect(controller.entries, hasLength(1));
    expect(
      controller.entries.single.feedback.severity,
      AppFeedbackSeverity.success,
    );

    // Se cierra solo.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('Prospecto creado'), findsNothing);
  });

  testWidgets('si la API rechaza, el error queda en el modal y no hay toast',
      (tester) async {
    await pumpPage(tester);
    source.failNextWrite = const HttpFailure(
      'Validación',
      statusCode: 422,
      fieldErrors: [ApiFieldError(field: 'idClte', error: 'formato inválido')],
    );
    await fillAndSubmit(tester);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Revisa los datos'), findsOneWidget);
    expect(find.textContaining('formato inválido'), findsOneWidget);
    expect(controller.entries, isEmpty);
    // El modal sigue abierto para corregir.
    expect(find.text('Cancelar'), findsOneWidget);
  });
}
