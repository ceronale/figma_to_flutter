import 'dart:convert';

import 'package:crm_api/crm_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('catálogo trae todas las páginas (>100) y se cachea', () async {
    var calls = 0;
    final mock = MockClient((request) async {
      calls++;
      final page = int.parse(request.url.queryParameters['page']!);
      final items = page == 1
          ? [for (var i = 1; i <= 100; i++) _status(i)]
          : [for (var i = 101; i <= 105; i++) _status(i)];
      return http.Response(
        jsonEncode({
          'infoMsg': {
            'id': 'x',
            'timestamp': '2026-12-10T00:00:00Z',
            'canal': 'API',
            'appId': 'test',
            'userId': null,
          },
          'code': 0,
          'message': 'ok',
          'meta': {
            'page': page,
            'limit': 100,
            'totalRecords': 105,
            'totalPages': 2,
          },
          'data': items,
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final repo = CatalogRepository(
      api: CatalogApi(
        ApiClient(
          config: const ApiConfig(baseUrl: 'http://test'),
          session: const StaticSessionProvider(
            Session(
              authorization: 'Bearer t',
              userId: 'u',
              carnetOficial: 'OF-1',
            ),
          ),
          httpClient: mock,
        ),
      ),
    );

    final first = await repo.getStatus();
    expect(first.errorOrNull, isNull);
    expect(first.valueOrNull!.length, 105);
    expect(calls, 2);

    final second = await repo.getStatus();
    expect(second.valueOrNull!.length, 105);
    expect(calls, 2, reason: 'segunda lectura sale del caché');

    await repo.getStatus(force: true);
    expect(calls, 4, reason: 'force vuelve a pedir a la API');
  });
}

Map<String, dynamic> _status(int id) => {
      'idStatus': id,
      'descripStatus': 'Estatus $id',
    };
