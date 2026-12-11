import 'package:crm_app/data/repositories/resumen_app_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/mock_api.dart';

Map<String, dynamic> _gestion(int reg, String accion, int idStatus,
        {String idClte = 'J1', String mto = '0'}) =>
    {
      'idReg': reg,
      'idClte': idClte,
      'accionComerc': accion,
      'idStatus': idStatus,
      'mtoOport': mto,
    };

void main() {
  test('Resumen: embudo por etapa y KPIs desde gestiones + pivote', () async {
    final container = mockContainer({
      '/totales-accion-vs-status': [
        {
          'accionComerc': 'Total',
          'esTotal': true,
          'totalClientes': 9,
          'totalMontoOportunidad': '125000.0',
        },
      ],
      '/gestiones': [
        _gestion(1, 'Captar fondos', 1),
        _gestion(2, 'Captar fondos', 4),
        _gestion(3, 'Captar fondos', 5),
        _gestion(4, 'Captar fondos', 7),
        _gestion(5, 'Incrementar saldo', 5),
        _gestion(6, 'Incrementar saldo', 6), // no logrado: no cuenta
        _gestion(7, 'Incrementar saldo', 99), // sin regla: no cuenta
      ],
    });
    addTearDown(container.dispose);

    final result = await ResumenAppRepository(container).load();
    expect(result.isOk, isTrue, reason: '${result.errorOrNull}');
    final snap = result.valueOrNull!;

    expect(
      snap.columns.map((c) => c.label),
      ['Captación', 'En gestión', 'Negocio logrado'],
    );
    expect(snap.kpis, [
      ('Total clientes', '9'),
      ('Gestiones realizadas', '3'),
      ('Negocio logrado', '1'),
      ('Oportunidad (\$)', '\$125.000,00'),
    ]);

    final captar = snap.funnel.firstWhere((r) => r.action == 'Captar fondos');
    final total = snap.funnel.firstWhere((r) => r.isTotal);
    final ids = snap.columns.map((c) => c.id).toList();
    expect([for (final id in ids) captar.countFor(id)], [1, 2, 1]);
    expect([for (final id in ids) total.countFor(id)], [1, 3, 1]);
    expect(snap.periodoLabel, 'Todas las gestiones');
  });

  test('Resumen: error de la API se propaga', () async {
    final container = mockContainer({});
    addTearDown(container.dispose);
    final result = await ResumenAppRepository(container).load();
    expect(result.isError, isTrue);
  });
}
