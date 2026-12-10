import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

import 'support/status_samples.dart';

Opportunity _o(
  String client, {
  String group = 'G1',
  String product = 'Captar',
  OpportunityStatus status = TestStatus.analisis,
  int? esp,
  String espLabel = '',
  String sector = 'Comercio',
  String contact = 'Presencial',
  String last = '01/12/2026',
}) =>
    Opportunity(
      campaignDate: '01/11/2026',
      clientName: client,
      clientId: 'J-$client',
      product: product,
      status: status,
      sector: sector,
      economicGroup: group,
      lastManagementDate: last,
      contactType: contact,
      idStatusEsp: esp,
      statusEspLabel: espLabel,
    );

void main() {
  final now = DateTime(2026, 12, 10);

  group('OpportunityFilters.matches', () {
    test('sin criterios todo coincide', () {
      expect(const OpportunityFilters().matches(_o('a')), isTrue);
      expect(const OpportunityFilters().isEmpty, isTrue);
    });

    test('cada criterio restringe y se combinan', () {
      final row = _o('a',
          group: 'G2',
          product: 'Otra',
          status: TestStatus.negociacion,
          esp: 506,
          espLabel: 'Interesado',
          sector: 'Personas',
          contact: 'Telefónico');
      bool m(OpportunityFilters f) => f.matches(row, now: now);

      expect(m(const OpportunityFilters(economicGroup: 'G2')), isTrue);
      expect(m(const OpportunityFilters(economicGroup: 'G1')), isFalse);
      expect(m(const OpportunityFilters(product: 'Otra')), isTrue);
      expect(m(const OpportunityFilters(status: TestStatus.analisis)), isFalse);
      expect(m(const OpportunityFilters(idStatusEsp: 506)), isTrue);
      expect(m(const OpportunityFilters(idStatusEsp: 507)), isFalse);
      expect(m(const OpportunityFilters(sector: 'Personas')), isTrue);
      expect(m(const OpportunityFilters(contactType: 'Presencial')), isFalse);
      expect(
        m(const OpportunityFilters(
          economicGroup: 'G2',
          status: TestStatus.negociacion,
          idStatusEsp: 506,
        )),
        isTrue,
      );
      expect(
        m(const OpportunityFilters(economicGroup: 'G2', idStatusEsp: 507)),
        isFalse,
      );
    });

    test('"Sin grupo asignado" coincide con grupo vacío', () {
      const f = OpportunityFilters(
        economicGroup: OpportunityFilters.unassignedEconomicGroup,
      );
      expect(f.matches(_o('a', group: '')), isTrue);
      expect(f.matches(_o('a', group: 'Sin grupo')), isTrue);
      expect(f.matches(_o('a', group: 'G1')), isFalse);
    });

    test('Última gestión: ventana de días y fechas ilegibles', () {
      const f7 = OpportunityFilters(lastManagement: LastManagementPeriod.days7);
      expect(f7.matches(_o('a', last: '10/12/2026'), now: now), isTrue);
      expect(f7.matches(_o('a', last: '03/12/2026'), now: now), isTrue);
      expect(f7.matches(_o('a', last: '02/12/2026'), now: now), isFalse);
      expect(f7.matches(_o('a', last: ''), now: now), isFalse);
      const f90 =
          OpportunityFilters(lastManagement: LastManagementPeriod.days90);
      expect(f90.matches(_o('a', last: '02/12/2026'), now: now), isTrue);
    });

    test('igualdad y conteo de activos', () {
      expect(
        const OpportunityFilters(sector: 'x', idStatusEsp: 1).activeCount,
        2,
      );
      expect(
        const OpportunityFilters(sector: 'x'),
        const OpportunityFilters(sector: 'x'),
      );
    });
  });

  group('OpportunityFilterOptions.fromRows', () {
    test('solo valores presentes en las filas, sin duplicados ni vacíos', () {
      final o = OpportunityFilterOptions.fromRows([
        _o('a', group: 'Beta', product: 'Z', sector: 'S2'),
        _o('b', group: 'alfa', product: 'A', sector: 'S1', contact: ''),
        _o('c', group: 'Beta', product: 'A', sector: '  '),
      ]);
      expect(o.groups, ['alfa', 'Beta']); // sin "Sin grupo asignado"
      expect(o.products, ['A', 'Z']);
      expect(o.sectors, ['S1', 'S2']);
      expect(o.contactTypes, ['Presencial']);
    });

    test('"Sin grupo asignado" solo si hay filas sin grupo', () {
      final o = OpportunityFilterOptions.fromRows([
        _o('a', group: ''),
        _o('b', group: 'G1'),
      ]);
      expect(o.groups, [OpportunityFilters.unassignedEconomicGroup, 'G1']);
    });

    test('estatus y esp presentes, esp ligado al estatus de su fila', () {
      final o = OpportunityFilterOptions.fromRows([
        _o('a', status: TestStatus.negociacion, esp: 507, espLabel: 'En proceso'),
        _o('b', status: TestStatus.analisis, esp: 401, espLabel: 'Agendado'),
        _o('c', status: TestStatus.analisis, esp: 401, espLabel: 'Agendado'),
        _o('d', status: TestStatus.analisis), // sin esp
      ]);
      expect(o.statuses, [TestStatus.analisis, TestStatus.negociacion]);
      expect(o.statusEsp.map((e) => (e.id, e.idStatus)), [(401, 4), (507, 5)]);
    });
  });

  group('FiltersPanel', () {
    Future<void> pump(
      WidgetTester tester,
      OpportunityFilterOptions options, {
      bool showStatus = true,
      ValueChanged<OpportunityFilters>? onSearch,
    }) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: FiltersPanel(
              options: options,
              showStatusFilter: showStatus,
              onSearch: onSearch,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final rows = [
      _o('a',
          group: 'G1',
          status: TestStatus.negociacion,
          esp: 507,
          espLabel: 'En proceso'),
      _o('b',
          group: 'G2',
          status: TestStatus.negociacion,
          esp: 506,
          espLabel: 'Interesado'),
      _o('c',
          group: 'G2',
          status: TestStatus.analisis,
          esp: 401,
          espLabel: 'Agendado por visitar'),
    ];

    testWidgets('muestra todos los criterios que tienen datos',
        (tester) async {
      await pump(tester, OpportunityFilterOptions.fromRows(rows));
      for (final label in [
        'Grupo económico',
        'Acción comercial',
        'Estatus',
        'Estatus esp',
        'Sector',
        'Tipo de contacto',
        'Última gestión',
      ]) {
        expect(find.textContaining(label), findsWidgets, reason: label);
      }
    });

    testWidgets('oculta los criterios sin opciones y los de estatus en logrados',
        (tester) async {
      await pump(
        tester,
        OpportunityFilterOptions.fromRows([_o('a', sector: '', contact: '')]),
        showStatus: false,
      );
      expect(find.textContaining('Sector'), findsNothing);
      expect(find.textContaining('Tipo de contacto'), findsNothing);
      expect(find.textContaining('Estatus'), findsNothing);
      expect(find.textContaining('Grupo económico'), findsOneWidget);
    });

    testWidgets('el esp se limita al estatus elegido', (tester) async {
      OpportunityFilters? result;
      await pump(
        tester,
        OpportunityFilterOptions.fromRows(rows),
        onSearch: (f) => result = f,
      );

      await tester.tap(find.byType(DropdownButton<OpportunityStatus>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Análisis').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButton<int>).first);
      await tester.pumpAndSettle();
      expect(find.text('Agendado por visitar'), findsWidgets);
      expect(find.text('En proceso'), findsNothing);
      await tester.tap(find.text('Agendado por visitar').last);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(AppPrimaryButton, 'Buscar'));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect(result?.status, TestStatus.analisis);
      expect(result?.idStatusEsp, 401);
    });

    testWidgets('cambiar de estatus descarta un esp que ya no aplica',
        (tester) async {
      OpportunityFilters? result;
      await pump(
        tester,
        OpportunityFilterOptions.fromRows(rows),
        onSearch: (f) => result = f,
      );

      await tester.tap(find.byType(DropdownButton<int>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('En proceso').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButton<OpportunityStatus>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Análisis').last);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(AppPrimaryButton, 'Buscar'));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect(result?.status, TestStatus.analisis);
      expect(result?.idStatusEsp, isNull);
    });

    testWidgets('con muchas opciones el select es buscable', (tester) async {
      final many = OpportunityFilterOptions(
        groups: [for (var i = 0; i < 30; i++) 'Grupo $i'],
      );
      await pump(tester, many);
      expect(find.byType(AppSearchableSelect<String>), findsOneWidget);
    });
  });
}
