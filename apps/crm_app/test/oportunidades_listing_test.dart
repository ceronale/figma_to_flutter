import 'package:crm_app/data/repositories/oportunidades_app_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/mock_api.dart';

Map<String, dynamic> _gestion(int reg, int idStatus, String descrip) => {
      'idReg': reg,
      'idClte': 'J$reg',
      'nomClte': 'Cliente $reg',
      'accionComerc': 'Captar fondos',
      'idAccionComerc': 1,
      'idStatus': idStatus,
      'descripStatus': descrip,
    };

void main() {
  final routes = {
    '/gestiones': [
      _gestion(1, 1, 'Captación'),
      _gestion(2, 4, 'Análisis'),
      _gestion(3, 6, 'Negocio no logrado'),
      _gestion(4, 7, 'Negocio logrado'),
      _gestion(5, 99, 'Estatus nuevo'),
    ],
    '/clientes': <Map<String, dynamic>>[],
    '/dim-grupos-economicos': <Map<String, dynamic>>[],
    '/dim-tipos-contacto': <Map<String, dynamic>>[],
  };

  test('listActivos: solo pipeline abierto (incluye estatus sin regla)',
      () async {
    final container = mockContainer(routes);
    addTearDown(container.dispose);
    final result = await OportunidadesAppRepository(container: container)
        .listActivos();
    expect(result.isOk, isTrue, reason: '${result.errorOrNull}');
    expect(result.valueOrNull!.map((o) => o.idReg), [1, 2, 5]);
  });

  test('listLogrados: solo negocio logrado', () async {
    final container = mockContainer(routes);
    addTearDown(container.dispose);
    final result = await OportunidadesAppRepository(container: container)
        .listLogrados();
    expect(result.isOk, isTrue, reason: '${result.errorOrNull}');
    expect(result.valueOrNull!.map((o) => o.idReg), [4]);
  });

  test('error de la API en gestiones se propaga', () async {
    final container = mockContainer({});
    addTearDown(container.dispose);
    final result = await OportunidadesAppRepository(container: container)
        .listActivos();
    expect(result.isError, isTrue);
  });
}
