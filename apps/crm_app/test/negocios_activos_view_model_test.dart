import 'package:crm_app/features/negocios_activos/negocios_activos_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

import 'support/fakes.dart';
import 'support/status_samples.dart';

Opportunity _row(int reg, OpportunityStatus status, {String product = 'Captar'}) =>
    Opportunity(
      campaignDate: '01/12/2026',
      clientName: 'Cliente $reg',
      clientId: 'J$reg',
      product: product,
      status: status,
      sector: 'S',
      economicGroup: 'G',
      lastManagementDate: '01/12/2026',
      idReg: reg,
    );

void main() {
  late FakeOportunidades source;
  late NegociosActivosViewModel vm;

  setUp(() {
    source = FakeOportunidades([
      _row(1, TestStatus.captacion),
      _row(2, TestStatus.analisis),
      _row(3, TestStatus.logrado), // no es activo
    ]);
    vm = NegociosActivosViewModel(
      oportunidades: source,
      catalog: const FakeCatalog(
        accionLabels: ['Captar', 'Otra'],
        grupoLabels: ['G'],
      ),
    );
    addTearDown(vm.dispose);
  });

  test('reload carga solo activos y los catálogos', () async {
    await vm.reload();
    expect(vm.initialLoading, isFalse);
    expect(vm.loadError, isFalse);
    expect(vm.rows.map((o) => o.idReg), [1, 2]);
    // Filtros: solo lo que existe en las filas (no el catálogo completo).
    expect(vm.filterOptions.products, ['Captar']);
    expect(vm.filterOptions.statuses, [TestStatus.captacion, TestStatus.analisis]);
    expect(vm.statusChoices, TestStatus.all);
  });

  test('error de carga y reintento', () async {
    source.failNextLoads = 1;
    await vm.reload();
    expect(vm.loadError, isTrue);
    expect(vm.rows, isEmpty);

    await vm.reload();
    expect(vm.loadError, isFalse);
    expect(vm.rows, hasLength(2));
  });

  test('búsqueda y filtro de estatus acotan la lista', () async {
    await vm.reload();
    vm.onSearchChanged('cliente 2');
    expect(vm.filtered.map((o) => o.idReg), [2]);

    vm.onSearchChanged('');
    await vm.afterFilterSearch(
      const OpportunityFilters(status: TestStatus.captacion),
    );
    expect(vm.filtered.map((o) => o.idReg), [1]);
  });

  test('applyManagement guarda por la fuente y recarga', () async {
    await vm.reload();
    final target = vm.rows.first;
    vm.openEdit(target);
    expect(vm.state, NegociosActivosUiState.editClient);

    await vm.applyManagement(target.copyWith(comments: 'nuevo'));

    expect(source.lastSaved?.comments, 'nuevo');
    expect(vm.state, NegociosActivosUiState.listDefault);
    expect(vm.rows.first.comments, 'nuevo');
    expect(vm.editError, isNull);
  });

  test('addProspect rechaza una acción que no está en el catálogo', () async {
    await vm.reload();
    await vm.addProspect(
      const AddProspectDraft(
        clientId: 'J9',
        clientName: 'Nuevo',
        product: 'Inventada',
        contactName: '',
        contactType: '',
        comments: '',
      ),
    );
    expect(vm.prospectError, 'La acción comercial no existe en el catálogo.');
    expect(source.rows, hasLength(3));
  });

  test('addProspect con acción válida crea y recarga', () async {
    await vm.reload();
    await vm.addProspect(
      const AddProspectDraft(
        clientId: 'J9',
        clientName: 'Nuevo',
        product: 'Captar',
        contactName: 'Ana',
        contactType: '',
        comments: 'hola',
      ),
    );
    expect(vm.prospectError, isNull);
    expect(vm.showAddProspect, isFalse);
    expect(source.rows, hasLength(4));
  });
}
