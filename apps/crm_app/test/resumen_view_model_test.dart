import 'package:crm_api/crm_api.dart';
import 'package:crm_app/data/repositories/resumen_app_repository.dart';
import 'package:crm_app/features/resumen/resumen_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

import 'support/fakes.dart';

class _FlakyResumen implements ResumenDataSource {
  _FlakyResumen(this.snapshot);

  final ResumenSnapshot snapshot;
  int failures = 1;

  @override
  Future<Result<ResumenSnapshot>> load({String? periodo}) async {
    if (failures > 0) {
      failures--;
      return const Err(NetworkFailure('Sin conexión'));
    }
    return Ok(snapshot);
  }
}

void main() {
  const snapshot = ResumenSnapshot(
    kpis: [('Total clientes', '3')],
    funnel: [FunnelRow(action: 'Total', counts: {1: 2}, isTotal: true)],
    columns: [FunnelColumn(id: 1, label: 'Captación')],
  );

  test('load publica el snapshot', () async {
    final vm = ResumenViewModel(resumen: FakeResumen(snapshot));
    addTearDown(vm.dispose);
    expect(vm.loading, isTrue);

    await vm.load();

    expect(vm.loading, isFalse);
    expect(vm.hasError, isFalse);
    expect(vm.data?.kpis, [('Total clientes', '3')]);
  });

  test('error y reintento', () async {
    final vm = ResumenViewModel(resumen: _FlakyResumen(snapshot));
    addTearDown(vm.dispose);

    await vm.load();
    expect(vm.hasError, isTrue);
    expect(vm.errorMessage, isNotNull);
    expect(vm.data, isNull);

    await vm.load();
    expect(vm.hasError, isFalse);
    expect(vm.errorMessage, isNull);
    expect(vm.data, isNotNull);
  });
}
