import 'dart:convert';

import 'package:crm_api/crm_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _info = {
  'id': '11111111-1111-1111-1111-111111111111',
  'timestamp': '2026-12-02T15:00:00Z',
  'canal': 'WEB',
  'appId': 'sistematica-appl',
  'userId': null,
};

ApiClient _client(
  MockClient mock, {
  SessionProvider? session,
}) =>
    ApiClient(
      config: const ApiConfig(timeout: Duration(seconds: 2)),
      session:
          session ?? const StaticSessionProvider(ConfigSessionProvider.demo),
      httpClient: mock,
    );

String _ok(Object data, {Map<String, Object?>? meta}) => jsonEncode({
      'infoMsg': _info,
      'code': 0,
      'message': 'ok',
      if (meta != null) 'meta': meta,
      'data': data,
    });

void main() {
  group('ApiClient: cuerpo que no es JSON', () {
    test('502 con HTML se reporta como error de servidor, no como decode',
        () async {
      var calls = 0;
      final c = _client(
        MockClient((_) async {
          calls++;
          return http.Response('<html>Bad gateway</html>', 502);
        }),
      );
      final r = await CatalogApi(c).listStatus();
      final e = r.errorOrNull;
      expect(e, isA<HttpFailure>());
      expect((e as HttpFailure).statusCode, 502);
      // GET: se reintentó (1 + 2).
      expect(calls, 3);
      c.close();
    });

    test('401 con HTML cierra la sesión (onUnauthorized)', () async {
      final session = MutableSessionProvider(
        baseAuthorization: 'Bearer x',
        tokenRefresher: ({bool force = false}) async => 'Bearer x',
      )..signIn(
          const Session(
            authorization: 'Bearer x',
            userId: 'a@b.com',
            carnetOficial: 'OF-1',
          ),
        );
      final c = _client(
        MockClient(
          (_) async => http.Response('<html>Unauthorized</html>', 401),
        ),
        session: session,
      );
      final r = await CatalogApi(c).listStatus();
      expect((r.errorOrNull as HttpFailure).statusCode, 401);
      expect(session.isSignedIn, isFalse);
      c.close();
    });

    test('2xx con HTML es DecodeFailure', () async {
      final c = _client(MockClient((_) async => http.Response('<html/>', 200)));
      final r = await CatalogApi(c).listStatus();
      expect(r.errorOrNull, isA<DecodeFailure>());
      c.close();
    });

    test('429 muestra un mensaje propio', () async {
      final c = _client(MockClient((_) async => http.Response('', 429)));
      final r = await CatalogApi(c).listStatus();
      final e = r.errorOrNull as HttpFailure;
      expect(e.statusCode, 429);
      expect(e.message, contains('Demasiadas solicitudes'));
      c.close();
    });

    test('error con "error" que no es texto conserva el status', () async {
      final c = _client(
        MockClient(
          (_) async => http.Response(
            jsonEncode({
              'error': {'x': 1},
              'errors': [
                {'field': 'a', 'error': 3, 'code': '7'},
              ],
            }),
            422,
          ),
        ),
      );
      final r = await CatalogApi(c).listStatus();
      final e = r.errorOrNull as HttpFailure;
      expect(e.statusCode, 422);
      c.close();
    });

    test('204 / cuerpo vacío en una mutación es éxito', () async {
      final c = _client(MockClient((_) async => http.Response('', 204)));
      final r = await c.patch<bool>(
        '/formulario-accion-comercial/1',
        data: const {'coment': 'x'},
        mapData: (_) => true,
      );
      expect(r.isOk, isTrue);
      c.close();
    });

    test('POST no se reintenta ante 500', () async {
      var calls = 0;
      final c = _client(
        MockClient((_) async {
          calls++;
          return http.Response('{}', 500);
        }),
      );
      final r = await c.post<bool>(
        '/x',
        data: const {},
        mapData: (_) => true,
      );
      expect(r.isError, isTrue);
      expect(calls, 1);
      c.close();
    });
  });

  group('DTOs tolerantes', () {
    test('un campo con otro tipo no tumba la lista', () async {
      final c = _client(
        MockClient(
          (_) async => http.Response(
            _ok(
              [
                {
                  'idReg': '12',
                  'idClte': 12345678, // número en lugar de texto
                  'nomClte': 'Ana',
                  'mtoOport': 100.5,
                  'idStatus': '3',
                },
                {'idReg': 2, 'idClte': 'V1', 'balance': 5},
              ],
              meta: {
                'page': '1',
                'limit': 100,
                'totalRecords': '2',
                'totalPages': 1,
              },
            ),
            200,
          ),
        ),
        session: const StaticSessionProvider(
          Session(
              authorization: 'Bearer t',
              userId: 'a@b.com',
              carnetOficial: 'OF-1'),
        ),
      );
      final r = await OficialApi(c).listSeguimiento();
      final page = r.valueOrNull!;
      expect(page.items, hasLength(2));
      expect(page.items.first.idClte, '12345678');
      expect(page.items.first.idReg, 12);
      expect(page.items.first.idStatus, 3);
      expect(page.items.first.mtoOport, '100.5');
      expect(page.totalRecords, 2);
      c.close();
    });

    test('alta exitosa sin idReg no se muestra como error', () {
      final r = RegistroProspectoResult.fromJson(const {'idClte': 'V1'});
      expect(r.idClte, 'V1');
      expect(r.idReg, 0);
    });

    test('InfoMsg y Meta incompletos no lanzan', () {
      expect(InfoMsg.fromJson(const {}).id, '');
      expect(Meta.fromJson(const {}).page, 1);
    });
  });

  group('OficialApi', () {
    test('sin oficial en sesión devuelve Err (no lanza)', () async {
      final c = _client(MockClient((_) async => http.Response('{}', 200)));
      final api = OficialApi(
        ApiClient(
          config: const ApiConfig(),
          session: const StaticSessionProvider(
            Session(authorization: 'Bearer t', userId: '', carnetOficial: ''),
          ),
          httpClient: MockClient((_) async => http.Response('{}', 200)),
        ),
      );
      final r = await api.getTotales(periodo: '2026-12');
      expect(r.isError, isTrue);
      c.close();
    });

    test('el carnet va codificado en la ruta', () async {
      String? rawPath;
      final c = ApiClient(
        config: const ApiConfig(),
        session: const StaticSessionProvider(
          Session(
            authorization: 'Bearer t',
            userId: 'a@b.com',
            carnetOficial: 'A/B?x#y',
          ),
        ),
        httpClient: MockClient((req) async {
          rawPath = req.url.path;
          return http.Response(
              _ok([], meta: {
                'page': 1,
                'limit': 20,
                'totalRecords': 0,
                'totalPages': 1,
              }),
              200);
        }),
      );
      await OficialApi(c).listSeguimiento();
      expect(rawPath, '/oficiales/A%2FB%3Fx%23y/seguimiento-clientes');
      c.close();
    });
  });

  group('fetchAllPages', () {
    PageResult<int> page(int p, List<int> items, {int totalPages = 3}) =>
        PageResult(
          items: items,
          page: p,
          limit: 2,
          totalRecords: 6,
          totalPages: totalPages,
        );

    test('una página con filas descartadas (más corta) no corta la lectura',
        () async {
      final calls = <int>[];
      final r = await fetchAllPages<int>(
        pageSize: 2,
        fetchPage: (q) async {
          calls.add(q.page);
          return Ok(
            switch (q.page) {
              1 => page(1, [1]), // el mapper descartó una fila
              2 => page(2, [3, 4]),
              _ => page(3, [5, 6]),
            },
          );
        },
      );
      expect(r.valueOrNull, [1, 3, 4, 5, 6]);
      expect(calls, [1, 2, 3]);
    });

    test('si la API ignora page (devuelve siempre la 1) corta sin duplicar',
        () async {
      var calls = 0;
      final r = await fetchAllPages<int>(
        pageSize: 2,
        fetchPage: (q) async {
          calls++;
          return Ok(page(1, [1, 2]));
        },
      );
      expect(r.valueOrNull, [1, 2]);
      expect(calls, 2);
    });

    test('keyOf descarta repetidos y avisa del tope', () async {
      var truncated = false;
      final r = await fetchAllPages<int>(
        pageSize: 2,
        maxPages: 2,
        keyOf: (i) => i,
        onTruncated: () => truncated = true,
        fetchPage: (q) async => Ok(
          page(q.page, [q.page * 2 - 1, q.page * 2], totalPages: 9),
        ),
      );
      expect(r.valueOrNull, [1, 2, 3, 4]);
      expect(truncated, isTrue);
    });
  });

  group('MutableSessionProvider.refresh', () {
    test('dos renovaciones a la vez comparten una sola llamada', () async {
      var calls = 0;
      final s = MutableSessionProvider(
        tokenRefresher: ({bool force = false}) async {
          calls++;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return 'Bearer new';
        },
      )..signIn(
          const Session(
            authorization: 'Bearer old',
            userId: 'a@b.com',
            carnetOficial: 'OF-1',
          ),
        );
      await Future.wait([s.refresh(), s.refresh()]);
      expect(calls, 1);
      expect(s.current.authorization, 'Bearer new');
      expect(s.isSignedIn, isTrue);
    });

    test('forzar mientras corre una normal vuelve a renovar', () async {
      final forces = <bool>[];
      final s = MutableSessionProvider(
        tokenRefresher: ({bool force = false}) async {
          forces.add(force);
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return 'Bearer t';
        },
      )..signIn(
          const Session(
            authorization: 'Bearer t',
            userId: 'a@b.com',
            carnetOficial: 'OF-1',
          ),
        );
      await Future.wait([s.refresh(), s.refresh(force: true)]);
      expect(forces, [false, true]);
    });
  });
}
