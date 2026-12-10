import 'dart:convert';

import 'package:crm_api/crm_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _alice = Session(
  authorization: 'Bearer a',
  userId: 'ana@x.com',
  carnetOficial: 'OF-1',
  displayName: 'Ana',
);

http.Response _ok(Object data) => http.Response(
      jsonEncode({
        'infoMsg': {
          'id': 'i',
          'timestamp': '2026-12-10T00:00:00Z',
          'canal': 'WEB',
          'appId': 'a',
          'userId': null,
        },
        'code': 0,
        'message': 'ok',
        'meta': {'page': 1, 'limit': 100, 'totalRecords': 1, 'totalPages': 1},
        'data': data,
      }),
      200,
      headers: {'content-type': 'application/json'},
    );

ApiClient _client(MockClient mock, SessionProvider session) => ApiClient(
      config: const ApiConfig(baseUrl: 'http://test'),
      session: session,
      httpClient: mock,
    );

void main() {
  group('MutableSessionProvider', () {
    test('antes del login solo tiene la credencial base, sin oficial', () {
      final s = MutableSessionProvider(baseAuthorization: 'Bearer base');
      expect(s.isSignedIn, isFalse);
      expect(s.current.authorization, 'Bearer base');
      expect(s.current.hasActor, isFalse);
    });

    test('signIn y signOut notifican y borran todo rastro del usuario', () {
      final s = MutableSessionProvider(baseAuthorization: 'Bearer base');
      var notified = 0;
      s.addListener(() => notified++);

      s.signIn(_alice);
      expect(s.isSignedIn, isTrue);
      expect(s.current.userId, 'ana@x.com');

      s.signOut();
      expect(s.isSignedIn, isFalse);
      expect(s.current.userId, isEmpty);
      expect(s.current.carnetOficial, isEmpty);
      expect(s.current.displayName, isEmpty);
      expect(s.current.authorization, 'Bearer base');
      expect(notified, 2);
    });

    test('la credencial base temporal se descarta al cerrar sesión', () {
      final s = MutableSessionProvider(baseAuthorization: '');
      s.setBaseAuthorization('Bearer jwt');
      expect(s.current.authorization, 'Bearer jwt');
      expect(s.isSignedIn, isFalse);

      s.signIn(_alice.copyWith(authorization: 'Bearer jwt'));
      s.signOut();
      expect(s.current.authorization, isEmpty);
    });

    test('un 401 irrecuperable cierra la sesión con motivo', () {
      final s = MutableSessionProvider()..signIn(_alice);
      s.onUnauthorized();
      expect(s.isSignedIn, isFalse);
      expect(s.expiredReason, contains('expiró'));
    });

    test('toString nunca imprime la credencial', () {
      expect(_alice.toString(), isNot(contains('Bearer a')));
      expect(_alice.toString(), contains('ana@x.com'));
    });

    test('refresh renueva la credencial; sin token cierra la sesión', () async {
      var next = 'Bearer nuevo';
      final s = MutableSessionProvider(
        tokenRefresher: ({bool force = false}) async =>
            next.isEmpty ? null : next,
      )..signIn(_alice);

      await s.refresh();
      expect(s.current.authorization, 'Bearer nuevo');
      expect(s.current.userId, 'ana@x.com');

      next = '';
      await s.refresh(force: true);
      expect(s.isSignedIn, isFalse);
    });

    test('si renovar lanza (sin red) se conserva la sesión', () async {
      final s = MutableSessionProvider(
        tokenRefresher: ({bool force = false}) async => throw Exception('net'),
      )..signIn(_alice);
      await s.refresh();
      expect(s.isSignedIn, isTrue);
      expect(s.current.authorization, 'Bearer a');
    });
  });

  group('ApiClient con sesión renovable', () {
    test('GET, POST, PUT y PATCH llevan Bearer; el body lleva userId',
        () async {
      final seen = <String, String?>{};
      final bodies = <String, Object?>{};
      final mock = MockClient((r) async {
        seen[r.method] = r.headers['Authorization'];
        bodies[r.method] = r.body.isEmpty ? null : jsonDecode(r.body);
        return _ok(<String, dynamic>{});
      });
      final session = MutableSessionProvider()..signIn(_alice);
      final client = _client(mock, session);
      addTearDown(client.close);

      T idn<T>(Object? o) => o as T;
      await client.get('/x', mapData: idn<Object?>);
      await client.post('/x', data: {}, mapData: idn<Object?>);
      await client.put('/x', data: {}, mapData: idn<Object?>);
      await client.patch('/x', data: {}, mapData: idn<Object?>);

      for (final m in ['GET', 'POST', 'PUT', 'PATCH']) {
        expect(seen[m], 'Bearer a', reason: m);
      }
      for (final m in ['POST', 'PUT', 'PATCH']) {
        final info = (bodies[m]! as Map)['infoMsg'] as Map;
        expect(info['userId'], 'ana@x.com', reason: m);
      }
    });

    test('un 401 renueva el token y reintenta una vez', () async {
      var calls = 0;
      final tokens = <String?>[];
      final mock = MockClient((r) async {
        calls++;
        tokens.add(r.headers['Authorization']);
        if (calls == 1) {
          return http.Response(jsonEncode({'error': 'expired'}), 401);
        }
        return _ok(<Object>[]);
      });
      var issued = 0;
      final session = MutableSessionProvider(
        tokenRefresher: ({bool force = false}) async =>
            force ? 'Bearer fresco${++issued}' : null,
      )..signIn(_alice);
      // Sin force el refresher devuelve null; simula token aún válido.
      final client = _client(
        mock,
        _Wrapped(session, onSoft: () {}),
      );
      addTearDown(client.close);

      final r = await client.get<Object?>('/x', mapData: (raw) => raw);
      expect(r.isOk, isTrue);
      expect(calls, 2);
      expect(tokens.last, 'Bearer fresco1');
      expect(session.isSignedIn, isTrue);
    });

    test('un 401 persistente cierra la sesión', () async {
      final mock = MockClient(
        (r) async => http.Response(jsonEncode({'error': 'no'}), 401),
      );
      final session = MutableSessionProvider(
        tokenRefresher: ({bool force = false}) async => 'Bearer a',
      )..signIn(_alice);
      final client = _client(mock, session);
      addTearDown(client.close);

      final r = await client.get<Object?>('/x', mapData: (raw) => raw);
      expect(r.isError, isTrue);
      expect(session.isSignedIn, isFalse);
      expect(session.expiredReason, isNotNull);
    });

    test('sin sesión renovable un 401 no cierra nada (sesión fija)', () async {
      final mock = MockClient(
        (r) async => http.Response(jsonEncode({'error': 'no'}), 401),
      );
      final client = _client(mock, const StaticSessionProvider(_alice));
      addTearDown(client.close);
      final r = await client.get<Object?>('/x', mapData: (raw) => raw);
      expect(r.errorOrNull, isA<HttpFailure>());
      expect((r.errorOrNull! as HttpFailure).statusCode, 401);
    });
  });

  group('CatalogRepository.findOficialByCorreo', () {
    CatalogRepository repo(List<Map<String, dynamic>> rows) {
      final mock = MockClient((r) async {
        expect(r.url.path, '/dim-oficiales');
        return _ok(rows);
      });
      final client = _client(mock, MutableSessionProvider());
      addTearDown(client.close);
      return CatalogRepository(api: CatalogApi(client));
    }

    test('encuentra ignorando mayúsculas y espacios', () async {
      final r = await repo([
        {
          'carnetOficial': 'OF-1',
          'correo': 'Ana.Torres@Example.com',
          'nomOficial': 'Ana'
        },
        {'carnetOficial': 'OF-2', 'correo': 'luis@x.com', 'nomOficial': 'Luis'},
      ]).findOficialByCorreo('  ana.torres@example.com ');
      expect(r.valueOrNull?.carnetOficial, 'OF-1');
    });

    test('correo inexistente o vacío devuelve null', () async {
      final repository = repo([
        {'carnetOficial': 'OF-1', 'correo': 'ana@x.com', 'nomOficial': 'Ana'},
      ]);
      expect((await repository.findOficialByCorreo('otro@x.com')).valueOrNull,
          isNull);
      expect((await repository.findOficialByCorreo('  ')).valueOrNull, isNull);
    });

    test('ignora filas sin carnet o correo', () async {
      final r = await repo([
        {'carnetOficial': '', 'correo': 'ana@x.com'},
      ]).findOficialByCorreo('ana@x.com');
      expect(r.valueOrNull, isNull);
    });
  });
}

/// Decorador: el refresher sin `force` devuelve null (no toca el token) para
/// que el test controle el momento exacto de la renovación forzada.
class _Wrapped implements RefreshableSession {
  _Wrapped(this.inner, {required this.onSoft});

  final MutableSessionProvider inner;
  final void Function() onSoft;

  @override
  Session get current => inner.current;

  @override
  Future<void> refresh({bool force = false}) async {
    if (!force) {
      onSoft();
      return;
    }
    await inner.refresh(force: true);
  }

  @override
  void onUnauthorized() => inner.onUnauthorized();
}
