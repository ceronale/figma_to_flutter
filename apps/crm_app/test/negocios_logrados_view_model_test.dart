import 'package:crm_app/features/negocios_logrados/negocios_logrados_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

import 'support/fakes.dart';
import 'support/status_samples.dart';

Opportunity _row(
  int reg,
  OpportunityStatus status, {
  String group = 'G1',
  String product = 'Captar',
}) =>
    Opportunity(
      campaignDate: '01/12/2026',
      clientName: 'Cliente $reg',
      clientId: 'J$reg',
      product: product,
      status: status,
      sector: 'S',
      economicGroup: group,
      lastManagementDate: '01/12/2026',
      idReg: reg,
    );

void main() {
  late FakeOportunidades source;
  late NegociosLogradosViewModel vm;

  setUp(() {
    source = FakeOportunidades([
      _row(1, TestStatus.logrado),
      _row(2, TestStatus.logrado, group: 'G2', product: 'Otra'),
      _row(3, TestStatus.analisis), // activo: no aparece
      _row(4, TestStatus.noLogrado), // perdido: no aparece
    ]);
    vm = NegociosLogradosViewModel(
      oportunidades: source,
      catalog: const FakeCatalog(
        accionLabels: ['Captar', 'Otra', 'Sin uso'],
        grupoLabels: ['G1', 'G2', 'G3'],
      ),
      pageSize: 1,
    );
    addTearDown(vm.dispose);
  });

  test('reload carga solo logrados y los filtros salen de los catálogos',
      () async {
    await vm.reload();
    expect(vm.initialLoading, isFalse);
    expect(vm.rows.map((o) => o.idReg), [1, 2]);
    expect(vm.productOptions, ['Captar', 'Otra', 'Sin uso']);
    expect(vm.groupOptions, containsAll(['G1', 'G2', 'G3']));
  });

  test('error de carga y reintento', () async {
    source.failNextLoads = 1;
    await vm.reload();
    expect(vm.loadError, isTrue);
    expect(vm.loadErrorMessage, isNotNull);

    await vm.reload();
    expect(vm.loadError, isFalse);
    expect(vm.rows, hasLength(2));
  });

  test('paginación y búsqueda', () async {
    await vm.reload();
    expect(vm.totalPages, 2);
    expect(vm.pageRows.map((o) => o.idReg), [1]);
    vm.goPage(2);
    expect(vm.pageRows.map((o) => o.idReg), [2]);

    vm.onSearchChanged('cliente 1');
    expect(vm.page, 1);
    expect(vm.filtered.map((o) => o.idReg), [1]);
    expect(vm.totalPages, 1);
  });

  test('filtro por acción y limpiar filtros', () async {
    await vm.reload();
    await vm.afterFilterSearch(const OpportunityFilters(product: 'Otra'));
    expect(vm.filtered.map((o) => o.idReg), [2]);
    expect(vm.filtersOpen, isFalse);

    vm.clearFilters();
    expect(vm.filters.isEmpty, isTrue);
    expect(vm.filtered, hasLength(2));
  });
}
