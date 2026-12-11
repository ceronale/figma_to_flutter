import 'package:crm_app/data/repositories/oportunidades_app_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/mock_api.dart';

Map<String, dynamic> _gestion(
  int reg,
  int idStatus,
  String descrip, {
  (int, String)? esp,
}) =>
    {
      'idReg': reg,
      'idClte': 'J$reg',
      'nomClte': 'Cliente $reg',
      'accionComerc': 'Captar fondos',
      'idAccionComerc': 1,
      'idStatus': idStatus,
      'descripStatus': descrip,
      if (esp != null) 'idStatusEsp': esp.$1,
      if (esp != null) 'descripStatusEsp': esp.$2,
      if (esp == null) 'coment': 'solo comentario',
    };

void main() {
  final routes = {
    '/gestiones': [
      _gestion(1, 1, 'Captación'),
      _gestion(2, 4, 'Análisis', esp: (401, 'Agendado por visitar')),
      _gestion(3, 6, 'Negocio no logrado'),
      _gestion(4, 7, 'Negocio logrado'),
      _gestion(5, 99, 'Estatus nuevo'),
    ],
    '/clientes': <Map<String, dynamic>>[],
    '/dim-grupos-economicos': <Map<String, dynamic>>[],
    '/dim-tipos-contacto': <Map<String, dynamic>>[],
  };

  test('listActivos: todo menos logrado (incluye no logrado y estatus sin regla)',
      () async {
    final container = mockContainer(routes);
    addTearDown(container.dispose);
    final result = await OportunidadesAppRepository(container: container)
        .listActivos();
    expect(result.isOk, isTrue, reason: '${result.errorOrNull}');
    expect(result.valueOrNull!.map((o) => o.idReg), [1, 2, 3, 5]);
  });

  test('listLogrados: solo negocio logrado', () async {
    final container = mockContainer(routes);
    addTearDown(container.dispose);
    final result = await OportunidadesAppRepository(container: container)
        .listLogrados();
    expect(result.isOk, isTrue, reason: '${result.errorOrNull}');
    expect(result.valueOrNull!.map((o) => o.idReg), [4]);
  });

  test('el Estatus esp viaja a la fila y no se confunde con el comentario',
      () async {
    final container = mockContainer(routes);
    addTearDown(container.dispose);
    final rows = (await OportunidadesAppRepository(container: container)
            .listActivos())
        .valueOrNull!;

    final conEsp = rows.firstWhere((o) => o.idReg == 2);
    expect(conEsp.idStatusEsp, 401);
    expect(conEsp.statusEspLabel, 'Agendado por visitar');
    expect(conEsp.comments, isEmpty);

    final sinEsp = rows.firstWhere((o) => o.idReg == 1);
    expect(sinEsp.statusEspLabel, isEmpty);
    expect(sinEsp.comments, 'solo comentario');
  });

  test('error de la API en gestiones se propaga', () async {
    final container = mockContainer({});
    addTearDown(container.dispose);
    final result = await OportunidadesAppRepository(container: container)
        .listActivos();
    expect(result.isError, isTrue);
  });
}
