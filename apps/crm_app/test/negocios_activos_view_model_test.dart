import 'package:crm_api/crm_api.dart';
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
  late RecordingFeedbackSink feedback;

  setUp(() {
    source = FakeOportunidades([
      _row(1, TestStatus.captacion),
      _row(2, TestStatus.analisis),
      _row(3, TestStatus.logrado), // no es activo
    ]);
    feedback = RecordingFeedbackSink();
    vm = NegociosActivosViewModel(
      oportunidades: source,
      catalog: const FakeCatalog(
        accionLabels: ['Captar', 'Otra'],
        grupoLabels: ['G'],
      ),
      feedback: feedback,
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

  AddProspectDraft draft({String product = 'Captar'}) => AddProspectDraft(
        clientId: 'J9',
        clientName: 'Nuevo SA',
        product: product,
        contactName: 'Ana',
        contactType: '',
        comments: '',
      );

  group('feedback', () {
    test('crear prospecto avisa el éxito', () async {
      await vm.reload();
      await vm.addProspect(draft());
      expect(
        feedback.successes.single,
        'Prospecto creado|Nuevo SA se añadió a Negocios activos.',
      );
      expect(feedback.errors, isEmpty);
    });

    test('crear prospecto con error de campo deja el mensaje en el modal',
        () async {
      await vm.reload();
      source.failNextWrite = const HttpFailure(
        'Validación',
        statusCode: 422,
        fieldErrors: [ApiFieldError(field: 'idClte', error: 'formato inválido')],
      );
      await vm.addProspect(draft());

      expect(vm.prospectErrorTitle, 'Revisa los datos');
      expect(vm.prospectError, 'Cédula-RIF: formato inválido');
      expect(vm.showAddProspect, isTrue);
      expect(feedback.successes, isEmpty);

      vm.dismissProspectError();
      expect(vm.prospectError, isNull);
    });

    test('guardar gestión avisa el éxito y el error queda en el panel',
        () async {
      await vm.reload();
      final target = vm.rows.first;
      await vm.applyManagement(target.copyWith(comments: 'x'));
      expect(feedback.successes.single, startsWith('Gestión actualizada|'));

      source.failNextWrite = const HttpFailure('x', statusCode: 403);
      vm.openEdit(vm.rows.first);
      await vm.applyManagement(vm.rows.first.copyWith(comments: 'y'));
      expect(vm.editErrorTitle, 'Sin permiso');
      expect(vm.state, NegociosActivosUiState.editClient);
      expect(feedback.successes, hasLength(1));
    });

    test('gestión masiva avisa cuántas se actualizaron', () async {
      await vm.reload();
      await vm.applyBulkManagement([vm.rows[0], vm.rows[1]]);
      expect(
        feedback.successes.single,
        'Gestión masiva guardada|Se actualizaron 2 gestiones.',
      );
    });

    test('recarga fallida con datos conserva las filas y avisa en línea',
        () async {
      await vm.reload();
      source.failNextLoads = 1;
      await vm.reload();

      expect(vm.loadError, isFalse);
      expect(vm.rows, hasLength(2));
      expect(vm.refreshError, contains('servidor'));

      await vm.reload();
      expect(vm.refreshError, isNull);
    });

    test('primera carga fallida muestra título y mensaje claros', () async {
      source.failNextLoads = 1;
      await vm.reload();
      expect(vm.loadError, isTrue);
      expect(vm.loadErrorTitle, 'No se pudo cargar las oportunidades');
      expect(vm.loadErrorMessage, isNot(contains('NetworkFailure')));
    });

    test('detalle de cliente que falla avisa con reintentar', () async {
      await vm.reload();
      source.failNextEnrich = true;
      await vm.openDetail(vm.rows.first);

      expect(feedback.lastError, startsWith('Sin conexión|'));
      final retry = feedback.retries.single;
      expect(retry, isNotNull);
      retry!();
      await Future<void>.delayed(Duration.zero);
      expect(feedback.errors, hasLength(1)); // el reintento ya no falla
    });

    test('si falla un catálogo avisa una sola vez', () async {
      final failing = NegociosActivosViewModel(
        oportunidades: source,
        catalog: const FakeCatalog(failAcciones: true),
        feedback: feedback,
      );
      addTearDown(failing.dispose);

      await failing.reload();
      await failing.reload();
      expect(feedback.warnings, hasLength(1));
      expect(feedback.warnings.single, startsWith('Listas incompletas|'));
    });

    test('buscar un RIF inexistente se trata como cliente nuevo', () async {
      // FakeOportunidades responde "no existe"; el fallo real lo cubre el hint.
      final hint = await vm.lookupProspectClient('J123');
      expect(hint, isNull); // no existe → cliente nuevo
    });
  });
}