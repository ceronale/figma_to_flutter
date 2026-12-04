import 'dart:convert';

import 'package:crm_api/crm_api.dart';
import 'package:crm_app/data/repositories/agenda_app_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ui/ui.dart';

void main() {
  test('createEvent no usa idVisita fijo 200 y reintenta en 409', () async {
    final postedIds = <int>[];
    var listCalls = 0;
    const config = ApiConfig(baseUrl: 'http://test');

    final mock = MockClient((request) async {
      final path = request.url.path;
      Map<String, dynamic> envelope(Object data, {Map<String, dynamic>? meta}) =>
          {
            'infoMsg': {
              'id': 'i',
              'timestamp': '2026-12-04T00:00:00Z',
              'canal': 'API',
              'appId': 'sistematica-appl',
              'userId': null,
            },
            'code': 0,
            'message': 'ok',
            if (meta != null) 'meta': meta,
            'data': data,
          };

      if (request.method == 'GET' && path.endsWith('/visitas-mensuales')) {
        listCalls++;
        return http.Response(
          jsonEncode(envelope([
            {
              'idVisita': 4,
              'codGrupo': '1323132',
              'indicAgenda': true,
              'idTipoContacto': 1,
              'fchHhVisita': '2026-11-21T08:00:00',
              'indicVisita': true,
              'fchActActualiz': '2026-11-21',
            },
          ], meta: {
            'page': 1,
            'limit': 20,
            'totalRecords': 1,
            'totalPages': 1,
          })),
          200,
          headers: {'content-type': 'application/json'},
        );
      }

      if (request.method == 'GET' && path.contains('dim-grupos')) {
        return http.Response(
          jsonEncode(envelope([
            {'codGrupo': '1323132', 'nomGrupo': 'Grupo Demo'},
          ], meta: {
            'page': 1,
            'limit': 50,
            'totalRecords': 1,
            'totalPages': 1,
          })),
          200,
          headers: {'content-type': 'application/json'},
        );
      }

      if (request.method == 'POST' && path.endsWith('/visitas-mensuales')) {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final data = Map<String, dynamic>.from(body['data'] as Map);
        final id = (data['idVisita'] as num).toInt();
        postedIds.add(id);

        if (postedIds.length == 1) {
          return http.Response(
            jsonEncode({
              'infoMsg': body['infoMsg'],
              'code': 409,
              'type': 'CONFLICT',
              'error': 'Conflicto de Datos',
              'path': '/visitas-mensuales',
              'errors': [
                {
                  'code': 409,
                  'field': 'idVisita',
                  'error': "Ya existe una visita mensual con idVisita '$id'",
                },
              ],
            }),
            409,
            headers: {'content-type': 'application/json'},
          );
        }

        return http.Response(
          jsonEncode(envelope(data)),
          200,
          headers: {'content-type': 'application/json'},
        );
      }

      return http.Response('not found ${request.method} $path', 404);
    });

    final container = CrmApiContainer(
      config,
      client: ApiClient(config: config, httpClient: mock),
    );
    addTearDown(container.dispose);

    final repo = AgendaAppRepository(container);
    final start = DateTime(2026, 12, 4, 11);
    final result = await repo.createEvent(
      AgendaEventDraft(
        start: start,
        end: start.add(const Duration(hours: 1)),
        clientName: '1323132',
        topic: 'Visita comercial',
        notes: '',
      ),
    );

    expect(result.isOk, isTrue, reason: '${result.errorOrNull}');
    expect(listCalls, greaterThanOrEqualTo(1));
    expect(postedIds, isNotEmpty);
    expect(postedIds.first, isNot(200),
        reason: 'no debe reutilizar el id fijo viejo');
    expect(postedIds.length, 2); // 409 + retry OK
    expect(result.valueOrNull!.visitaId, postedIds.last);
    expect(result.valueOrNull!.start.hour, 11);
  });
}
