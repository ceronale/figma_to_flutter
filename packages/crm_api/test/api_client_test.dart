import 'dart:convert';

import 'package:crm_api/crm_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('GET parses SuccessBase envelope and meta', () async {
    final mock = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/dim-status');
      expect(request.headers['Authorization'], 'Bearer test');
      return http.Response(
        jsonEncode({
          'infoMsg': {
            'id': '11111111-1111-1111-1111-111111111111',
            'timestamp': '2026-12-02T15:00:00Z',
            'canal': 'WEB',
            'appId': 'sistematica-appl',
            'userId': 'a@b.com',
          },
          'code': 0,
          'message': 'Consulta realizada con éxito',
          'meta': {
            'page': 1,
            'limit': 20,
            'totalRecords': 1,
            'totalPages': 1,
          },
          'data': [
            {'idStatus': 1, 'descripStatus': 'Captación'},
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final client = ApiClient(
      config: const ApiConfig(),
      session: const StaticSessionProvider(
        Session(
          authorization: 'Bearer test',
          userId: 'a@b.com',
          carnetOficial: 'OF-1',
        ),
      ),
      httpClient: mock,
    );
    final api = CatalogApi(client);
    final result = await api.listStatus();

    expect(result.isOk, isTrue);
    final page = result.valueOrNull!;
    expect(page.items, hasLength(1));
    expect(page.items.first.label, 'Captación');
    expect(page.totalRecords, 1);
    client.close();
  });

  test('POST wraps infoMsg + data envelope', () async {
    Map<String, dynamic>? body;
    final mock = MockClient((request) async {
      body = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'infoMsg': body!['infoMsg'],
          'code': 0,
          'message': 'Registro creado con éxito',
          'data': {
            'clienteExistia': false,
            'idReg': 99,
            'idClte': 'V19884556',
            'nomClte': 'Valeria Gómez',
            'idStatus': 1,
            'idStatusEsp': 1,
            'descripStatus': 'Captación',
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final client = ApiClient(
      config: const ApiConfig(),
      session: const StaticSessionProvider(
        Session(
          authorization: 'tok',
          userId: 'oficial@bank.com',
          carnetOficial: '1001',
        ),
      ),
      httpClient: mock,
    );
    final api = OficialApi(client);
    final result = await api.registrarProspecto(
      const RegistroProspectoRequest(
        idClte: 'V19884556',
        idAccionComerc: 10,
        nomClte: 'Valeria Gómez',
        nomContacto: 'Valeria Gómez',
      ),
    );

    expect(result.isOk, isTrue);
    expect(body, isNotNull);
    expect(body!['infoMsg']['appId'], 'sistematica-appl');
    expect(body!['infoMsg']['userId'], 'oficial@bank.com');
    expect(body!['data']['idClte'], 'V19884556');
    expect(result.valueOrNull!.idReg, 99);
    client.close();
  });

  test('HTTP error maps to Err', () async {
    final mock = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'infoMsg': {
            'id': '11111111-1111-1111-1111-111111111111',
            'timestamp': '2026-12-02T15:00:00Z',
            'canal': 'WEB',
            'appId': 'sistematica-appl',
            'userId': null,
          },
          'code': 400,
          'type': 'VALIDATION',
          'error': 'Datos inválidos',
          'path': '/dim-status',
          'errors': [
            {'code': 400, 'field': 'page', 'error': 'Debe ser >= 1'},
          ],
        }),
        400,
        headers: {'content-type': 'application/json'},
      );
    });

    final client = ApiClient(
      config: const ApiConfig(),
      session: const StaticSessionProvider(ConfigSessionProvider.demo),
      httpClient: mock,
    );
    final result = await CatalogApi(client).listStatus();
    expect(result.isError, isTrue);
    expect(result.errorOrNull, isA<HttpFailure>());
    client.close();
  });
}
