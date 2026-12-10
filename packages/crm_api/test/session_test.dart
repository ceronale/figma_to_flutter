import 'dart:convert';

import 'package:crm_api/crm_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Sesión que cambia en caliente (simula un login / cambio de usuario).
class _MutableSession implements SessionProvider {
  _MutableSession(this.current);

  @override
  Session current;
}

void main() {
  test('las peticiones usan la sesión vigente, no una copia fija', () async {
    final seen = <({String auth, Map<String, String> query, String path})>[];
    final mock = MockClient((request) async {
      seen.add((
        auth: request.headers['Authorization'] ?? '',
        query: request.url.queryParameters,
        path: request.url.path,
      ));
      return http.Response(
        jsonEncode({
          'infoMsg': {
            'id': 'i',
            'timestamp': '2026-12-10T00:00:00Z',
            'canal': 'API',
            'appId': 'a',
            'userId': null,
          },
          'code': 0,
          'message': 'ok',
          'meta': {'page': 1, 'limit': 20, 'totalRecords': 0, 'totalPages': 1},
          'data': <Object>[],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final session = _MutableSession(
      const Session(
        authorization: 'Bearer uno',
        userId: 'uno@banco.com',
        carnetOficial: 'OF-1',
      ),
    );
    final client = ApiClient(
      config: const ApiConfig(baseUrl: 'http://test'),
      session: session,
      httpClient: mock,
    );
    addTearDown(client.close);
    final api = OficialApi(client);

    await api.listGestiones();
    session.current = const Session(
      authorization: 'Bearer dos',
      userId: 'dos@banco.com',
      carnetOficial: 'OF-2',
    );
    await api.listGestiones();

    expect(seen, hasLength(2));
    expect(seen[0].auth, 'Bearer uno');
    expect(seen[0].path, '/oficiales/OF-1/gestiones');
    expect(seen[0].query['correo'], 'uno@banco.com');
    expect(seen[1].auth, 'Bearer dos');
    expect(seen[1].path, '/oficiales/OF-2/gestiones');
    expect(seen[1].query['correo'], 'dos@banco.com');
  });

  test('infoMsg del envelope lleva el usuario de la sesión', () {
    final client = ApiClient(
      config: const ApiConfig(),
      session: const StaticSessionProvider(
        Session(authorization: 't', userId: 'x@y.com', carnetOficial: 'OF-9'),
      ),
    );
    addTearDown(client.close);
    expect(client.buildInfoMsg().userId, 'x@y.com');
  });

  test('sin --dart-define la sesión por defecto es la demo', () {
    final s = ConfigSessionProvider().current;
    const demo = ConfigSessionProvider.demo;
    expect(s.authorization, demo.authorization);
    expect(s.userId, demo.userId);
    expect(s.carnetOficial, demo.carnetOficial);
  });

  test('Session arma los query de actor sin valores vacíos', () {
    const s = Session(authorization: '', userId: ' a@b.com ', carnetOficial: '');
    expect(s.hasAuth, isFalse);
    expect(s.hasActor, isFalse);
    expect(s.correoQuery, {'correo': 'a@b.com'});
    expect(s.actorQuery, {'correo': 'a@b.com'});
  });
}
