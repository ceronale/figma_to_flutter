import 'package:crm_app/features/agenda/agenda_page.dart';
import 'package:crm_app/features/negocios_activos/negocios_activos_page.dart';
import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

import 'fixtures/agenda_fixture.dart';
import 'support/fakes.dart';
import 'support/fixture_app.dart';
import 'support/status_samples.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1920, 1080));
    await tester.pumpWidget(const FixtureApp());
    await tester.pumpAndSettle();
  }

  Widget agendaHarness() {
    final now = DateTime(2026, 12, 1);
    final deps = fakeDependencies(
      agenda: FakeAgenda(
        events: agendaEventsFixture(now),
        prospects: agendaProspectsFixture(),
      ),
    );
    return MaterialApp(
      theme: AppTheme.light(),
      home: withDependencies(
        deps,
        Scaffold(body: AgendaPage(now: now)),
      ),
    );
  }

  testWidgets('renders Negocios activos with new columns', (tester) async {
    await pumpApp(tester);

    expect(find.textContaining('Gestión de Negocios'), findsOneWidget);
    expect(
      find.image(
        const AssetImage('assets/logo_mercantil_full.png', package: 'ui'),
      ),
      findsOneWidget,
    );
    expect(find.text('Negocios activos'), findsWidgets);
    expect(find.text('Añadir Prospecto'), findsOneWidget);
    expect(find.text('Estatus esp'), findsOneWidget);
    expect(find.text('Agendado por visitar'), findsWidgets);
    expect(find.text('Sector'), findsOneWidget);
    expect(find.text('Grupo económico'), findsOneWidget);
    expect(find.text('Última gestión'), findsOneWidget);
    expect(find.text('Motivo del estatus'), findsNothing);
    expect(find.text('Valeria Gómez'), findsWidgets);
    expect(find.text('Grupo Mercantil'), findsWidgets);
  });

  testWidgets('Resumen has no search or add prospect', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Resumen'));
    await tester.pumpAndSettle();
    expect(find.text('Total clientes'), findsOneWidget);
    expect(find.text('Todas las gestiones'), findsOneWidget);
    expect(find.text('15'), findsWidgets);
    expect(find.text('Añadir Prospecto'), findsNothing);
    expect(find.byType(AppSearchField), findsNothing);
    expect(find.byTooltip('Filtro'), findsNothing);
  });

  testWidgets('navigates to Agenda', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Agenda'));
    await tester.pumpAndSettle();
    expect(find.text('Citas del día'), findsOneWidget);
    expect(find.text('Agendar cita'), findsOneWidget);
    expect(find.text('Victoria Gómez'), findsWidgets);
  });

  testWidgets('Agenda mass mode saves into week calendar', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1920, 1080));
    await tester.pumpWidget(agendaHarness());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Agendar masivo'));
    await tester.pumpAndSettle();
    expect(find.text('Mis clientes para agendar (8)'), findsOneWidget);
    expect(find.text('Guardar agenda'), findsOneWidget);

    await tester.tap(find.text('Inversiones Andinas, C.A.'));
    await tester.pumpAndSettle();
    expect(find.text('Limpiar selección'), findsOneWidget);
    expect(find.text('Hora'), findsWidgets);

    await tester.tap(find.text('Guardar agenda'));
    await tester.pumpAndSettle();

    expect(find.text('Agendar cita'), findsOneWidget);
    expect(find.text('Inversiones Andinas, C.A.'), findsWidgets);
  });

  testWidgets('Agenda creates event and syncs day panel', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1920, 1080));
    await tester.pumpWidget(agendaHarness());
    await tester.pumpAndSettle();

    expect(find.textContaining('Martes 1 de diciembre'), findsOneWidget);
    expect(find.text('Victoria Gómez'), findsWidgets);

    await tester.tap(find.text('Agendar cita').first);
    await tester.pumpAndSettle();
    expect(find.text('Reserva de cita'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AgendaReservePanel),
        matching: find.text('Selecciona...'),
      ),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(
        of: find.byType(AgendaReservePanel),
        matching: find.text('Selecciona...'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsWidgets);
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byType(AgendaReservePanel),
        matching: find.byType(TextField).last,
      ),
      'Nota de prueba',
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(AgendaReservePanel),
        matching: find.text('Agendar cita'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Reserva de cita'), findsNothing);
    expect(find.text('Citas del día'), findsOneWidget);
  });

  testWidgets('Agenda opens edit panel for existing event', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1920, 1080));
    await tester.pumpWidget(agendaHarness());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Victoria Gómez').first);
    await tester.pumpAndSettle();

    expect(find.text('Editar cita'), findsOneWidget);
    expect(find.text('Guardar cambios'), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byType(AgendaReservePanel),
        matching: find.byType(TextField).first,
      ),
      'Seguimiento actualizado',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();

    expect(find.text('Editar cita'), findsNothing);
    expect(find.text('Seguimiento actualizado'), findsWidgets);
  });

  testWidgets('pencil opens gestión with masiva section', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Editar gestión').first);
    await tester.pumpAndSettle();
    expect(find.text('Editar gestión'), findsOneWidget);
    expect(find.text('Esta gestión'), findsOneWidget);
    expect(find.text('Gestión masiva'), findsOneWidget);
    expect(find.text('Monto logrado'), findsOneWidget);

    await tester.tap(find.text('Gestión masiva'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Aplicar a todas ('),
      findsOneWidget,
    );
    expect(find.text('Estatus para todas'), findsOneWidget);
    expect(find.text('Estatus esp para todas'), findsOneWidget);
    expect(find.text('Aplicar a todas'), findsWidgets);
    expect(find.text('Personalizar'), findsWidgets);
    expect(find.text('Crédito hipotecario'), findsWidgets);
  });

  testWidgets('detalle: posición=cuentas, productos=acciones', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Ver detalle').first);
    await tester.pumpAndSettle();
    expect(find.text('Detalle del cliente'), findsOneWidget);
    expect(find.text('Contacto'), findsOneWidget);
    expect(find.text('Contacto empresa'), findsOneWidget);

    await tester.tap(find.text('Posición'));
    await tester.pumpAndSettle();
    expect(find.textContaining('cuentas'), findsOneWidget);
    expect(find.text('Cuenta de ahorro'), findsOneWidget);
    expect(find.text('****4521'), findsOneWidget);

    await tester.tap(find.text('Productos'));
    await tester.pumpAndSettle();
    expect(find.textContaining('acciones comerciales'), findsOneWidget);
    expect(find.text('Crédito hipotecario'), findsWidgets);
    expect(find.text('Editar masivo'), findsNothing);
  });

  testWidgets('filters use group action status', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Filtro'));
    await tester.pumpAndSettle();
    expect(find.text('Criterios de búsqueda'), findsOneWidget);
    expect(find.textContaining('Grupo económico'), findsWidgets);
    expect(find.textContaining('Acción comercial'), findsOneWidget);
    expect(find.textContaining('Estatus'), findsWidgets);

    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grupo Mercantil').last);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(AppPrimaryButton, 'Buscar'));
    await tester.pump();
    expect(find.text('Procesando…'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    expect(find.text('Actualizando oportunidades…'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 550));
    await tester.pumpAndSettle();
    expect(find.text('Criterios de búsqueda'), findsNothing);
  });

  testWidgets('search by name and identification', (tester) async {
    await pumpApp(tester);

    expect(find.byType(AppSearchField), findsOneWidget);
    await tester.enterText(
      find.byType(TextField).first,
      'torres',
    );
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(find.text('Daniel Torres'), findsWidgets);
    expect(find.text('Valeria Gómez'), findsNothing);

    await tester.enterText(find.byType(TextField).first, '19884556');
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(find.text('Valeria Gómez'), findsWidgets);
    expect(find.text('Daniel Torres'), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'gomez');
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(find.text('Valeria Gómez'), findsWidgets);
  });

  testWidgets('pagination slices rows and hides debug chips', (tester) async {
    await pumpApp(tester);

    expect(find.text('Paso:'), findsNothing);
    expect(find.text('listDefault'), findsNothing);
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('1–7 de 11'), findsOneWidget);

    expect(find.text('Valeria Gómez'), findsWidgets);
    expect(find.text('Transportes Méndez C.A.'), findsNothing);

    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.text('8–11 de 11'), findsOneWidget);
    expect(find.text('Transportes Méndez C.A.'), findsWidgets);
  });

  testWidgets('empty search shows empty state', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byType(TextField).first, 'zzz-no-match');
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(find.text('Sin resultados'), findsOneWidget);
    expect(find.textContaining('Prueba otra búsqueda'), findsOneWidget);
  });

  testWidgets('Negocios logrados: solo finiquitados, monto, sin editar',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Negocios logrados'));
    await tester.pumpAndSettle();

    expect(find.text('Negocios logrados'), findsWidgets);
    expect(find.text('Monto'), findsOneWidget);
    expect(find.text('Campaña'), findsNothing);
    expect(find.text('Acción'), findsNothing);
    expect(find.byTooltip('Editar gestión'), findsNothing);
    expect(find.byTooltip('Ver detalle'), findsNothing);
    expect(find.byType(AppSearchField), findsOneWidget);
    expect(find.byTooltip('Filtro'), findsOneWidget);
    expect(find.text('María Fernández'), findsWidgets);
    expect(find.text('45.000,00'), findsOneWidget);
    expect(find.text('Valeria Gómez'), findsNothing);
  });

  testWidgets('load error shows retry and recovers', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1920, 1080));
    final oportunidades = FakeOportunidades(const [
      Opportunity(
        campaignDate: '28/09/2026',
        clientName: 'Valeria Gómez',
        clientId: 'V-19.884.556',
        product: 'Crédito hipotecario',
        status: TestStatus.analisis,
        sector: 'Banca personal',
        economicGroup: 'Grupo Mercantil',
        lastManagementDate: '25/09/2026',
      ),
    ])..failNextLoads = 1;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: withDependencies(
          fakeDependencies(oportunidades: oportunidades),
          const NegociosActivosPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No se pudo cargar las oportunidades'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Valeria Gómez'), findsWidgets);
    expect(find.text('No se pudo cargar las oportunidades'), findsNothing);
  });
}