import 'dart:convert';

import 'package:crm_api/crm_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// API falsa a nivel HTTP para probar repositorios con el contenedor real.
///
/// [routes] mapea el final del path (`/gestiones`, `/dim-grupos-economicos`)
/// a las filas que devuelve el GET (una sola página). Lo que no esté
/// registrado responde 404.
CrmApiContainer mockContainer(
  Map<String, List<Map<String, dynamic>>> routes,
) {
  const config = ApiConfig(baseUrl: 'http://test');
  final client = MockClient((request) async {
    final path = request.url.path;
    if (request.method == 'GET') {
      for (final entry in routes.entries) {
        if (path.endsWith(entry.key)) {
          return http.Response(
            jsonEncode(_envelope(entry.value)),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
      }
    }
    return http.Response('not found ${request.method} $path', 404);
  });
  return CrmApiContainer(
    config,
    client: ApiClient(config: config, httpClient: client),
  );
}

Map<String, dynamic> _envelope(List<Map<String, dynamic>> rows) => {
      'infoMsg': {
        'id': 'i',
        'timestamp': '2026-12-10T00:00:00Z',
        'canal': 'API',
        'appId': 'sistematica-appl',
        'userId': null,
      },
      'code': 0,
      'message': 'ok',
      'meta': {
        'page': 1,
        'limit': 100,
        'totalRecords': rows.length,
        'totalPages': 1,
      },
      'data': rows,
    };
