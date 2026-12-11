import 'package:crm_api/crm_api.dart';
import 'package:crm_app/features/negocios_activos/negocios_activos_view_model.dart';
import 'package:crm_app/features/negocios_logrados/negocios_logrados_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

import 'support/fakes.dart';
import 'support/status_samples.dart';

Opportunity _row(int reg, OpportunityStatus status) => Opportunity(
      campaignDate: '01/12/2026',
      clientName: 'Cliente $reg',
      clientId: 'J$reg',
      product: 'Captar',
      status: status,
      sector: 'S',
      economicGroup: 'G',
      lastManagementDate: '01/12/2026',
      idReg: reg,
    );

const _draft = AddProspectDraft(
  clientId: 'J9',
  clientName: 'Nuevo SA',
  product: 'Captar',
  contactName: 'Ana',
  contactType: '',
  comments: '',
);

void main() {
  late FakeOportunidades source;
  late NegociosActivosViewModel vm;

  setUp(() {
    source = FakeOportunidades([
      _row(1, TestStatus.captacion),
      _row(2, TestStatus.analisis),
    ]);
    vm = NegociosActivosViewModel(
      oportunidades: source,
      catalog: const FakeCatalog(accionLabels: ['Captar'], grupoLabels: ['G']),
      agenda: FakeAgenda(),
    );
  });

  test('doble envío de prospecto crea un solo registro', () async {
    addTearDown(vm.dispose);
    await vm.reload();
    source.writeDelay = const Duration(milliseconds: 50);

    await Future.wait([vm.addProspect(_draft), vm.addProspect(_draft)]);

    expect(source.addCalls, 1);
  });

  test('doble guardado de gestión envía una sola vez', () async {
    addTearDown(vm.dispose);
    await vm.reload();
    final target = vm.rows.first;
    vm.openEdit(target);
    source.writeDelay = const Duration(milliseconds: 50);

    await Future.wait([
      vm.applyManagement(target.copyWith(comments: 'x')),
      vm.applyManagement(target.copyWith(comments: 'x')),
    ]);

    expect(source.saveCalls, 1);
  });

  test('si no se puede validar al cliente, no crea el prospecto', () async {
    addTearDown(vm.dispose);
    await vm.reload();
    source.failFind = true;

    await vm.addProspect(_draft);

    expect(source.addCalls, 0);
    expect(vm.prospectError, isNotNull);
    expect(vm.tableBusy, isFalse);
    expect(vm.showAddProspect, isTrue); // el modal sigue abierto
  });

  test('guardado masivo fallido recarga la tabla', () async {
    addTearDown(vm.dispose);
    await vm.reload();
    vm.openEdit(vm.rows.first);
    final loads = source.loadCalls;
    source.failNextWrite = const NetworkFailure('Sin conexión');

    await vm.applyBulkManagement([vm.rows.first.copyWith(comments: 'x')]);

    expect(vm.editError, isNotNull);
    expect(source.loadCalls, greaterThan(loads));
  });

  test('respuesta tardía tras dispose no lanza', () async {
    source.loadDelay = const Duration(milliseconds: 30);
    final pending = vm.reload();
    vm.dispose();
    await pending; // no debe lanzar "used after being disposed"
  });

  test('una recarga vieja no pisa a la más nueva', () async {
    addTearDown(vm.dispose);
    source.loadDelay = const Duration(milliseconds: 30);
    final first = vm.reload();
    // La primera ya está en vuelo; cambia el origen y pide otra.
    source.rows = [_row(5, TestStatus.captacion)];
    final second = vm.reload();
    await Future.wait([first, second]);

    expect(vm.rows.map((o) => o.idReg), [5]);
  });

  test('logrados: dispose en vuelo no lanza', () async {
    final logrados = NegociosLogradosViewModel(oportunidades: source);
    source.loadDelay = const Duration(milliseconds: 30);
    final pending = logrados.reload();
    logrados.dispose();
    await pending;
  });
}