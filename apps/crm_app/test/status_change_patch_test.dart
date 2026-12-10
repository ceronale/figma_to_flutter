import 'dart:convert';

import 'package:crm_api/crm_api.dart';
import 'package:crm_app/data/mappers/seguimiento_mapper.dart';
import 'package:crm_app/data/repositories/oportunidades_app_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ui/ui.dart';
import 'support/status_samples.dart';

Opportunity row({
  required OpportunityStatus status,
  int? idStatus,
  int? idStatusEsp,
  int? idReg = 5,
  int? idAccionComerc = 1,
}) =>
    Opportunity(
      campaignDate: '01/11/2026',
      clientName: 'Luis',
      clientId: 'J-31000111-2',
      product: 'Linea',
      status: status,
      sector: '',
      economicGroup: '',
      lastManagementDate: '',
      companyContact: 'Luis',
      comments: 'c',
      amountAchieved: '1',
      idReg: idReg,
      idAccionComerc: idAccionComerc,
      idStatus: idStatus,
      idStatusEsp: idStatusEsp,
    );

void main() {
  group('status change → PATCH body', () {
    test('cambio de status manda el esp elegido en la UI', () {
      final before = row(
        status: TestStatus.captacion,
        idStatus: 1,
        idStatusEsp: 101,
      );
      final after = before.copyWith(
        status: TestStatus.analisis,
        idStatusEsp: 401,
      );
      final body = patchFromOpportunity(after, before: before).toJson();
      expect(body['idStatus'], 4);
      expect(body['idStatusEsp'], 401);
    });

    test('cambio de status sin esp (grupo vacío) no inventa idStatusEsp', () {
      final before = row(
        status: TestStatus.analisis,
        idStatus: 4,
        idStatusEsp: 401,
      );
      final after = before.copyWith(
        status: TestStatus.captacion,
        clearIdStatusEsp: true,
      );
      final body = patchFromOpportunity(after, before: before).toJson();
      expect(body['idStatus'], 1);
      expect(body.containsKey('idStatusEsp'), isFalse);
    });
    test('unchanged status omits idStatus/idStatusEsp (solo meta)', () {
      final before = row(
        status: TestStatus.analisis,
        idStatus: 4,
        idStatusEsp: 401,
      );
      final after = before.copyWith(comments: 'nuevo comentario');
      final body = patchFromOpportunity(after, before: before).toJson();
      expect(body.containsKey('idStatus'), isFalse);
      expect(body.containsKey('idStatusEsp'), isFalse);
      expect(body['coment'], 'nuevo comentario');
    });

    test('solo cambia Status Esp → PATCH manda idStatus + idStatusEsp', () {
      final before = row(
        status: TestStatus.analisis,
        idStatus: 4,
        idStatusEsp: 401,
      );
      final after = before.copyWith(idStatusEsp: 405);
      final body = patchFromOpportunity(after, before: before).toJson();
      expect(body['idStatus'], 4);
      expect(body['idStatusEsp'], 405);
    });

    test('cambio de status usa esp elegido en UI', () {
      final before = row(
        status: TestStatus.captacion,
        idStatus: 1,
        idStatusEsp: 101,
      );
      final after = before.copyWith(
        status: TestStatus.negociacion,
        idStatusEsp: 506,
      );
      final body = patchFromOpportunity(after, before: before).toJson();
      expect(body['idStatus'], 5);
      expect(body['idStatusEsp'], 506);
    });
  });
  test('FormularioApi PATCH envelope has idStatusEsp when status changes',
      () async {
    Map<String, dynamic>? sent;
    final mock = MockClient((request) async {
      expect(request.method, 'PATCH');
      expect(request.url.path, '/formularios-accion-comercial/5');
      sent = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'infoMsg': sent!['infoMsg'],
          'code': 0,
          'message': 'ok',
          'data': {
            'idReg': 5,
            'idStatus': 4,
            'idStatusEsp': 401,
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final api = FormularioApi(
      ApiClient(
        config: const ApiConfig(baseUrl: 'http://test'),
        session: const StaticSessionProvider(
          Session(
            authorization: 'Bearer t',
            userId: 'ana@test',
            carnetOficial: 'OF-1',
          ),
        ),
        httpClient: mock,
      ),
    );

    final before = row(
      status: TestStatus.captacion,
      idStatus: 1,
      idStatusEsp: 101,
    );
    final after = before.copyWith(
      status: TestStatus.analisis,
      idStatusEsp: 401,
    );
    final body = patchFromOpportunity(after, before: before);
    final result = await api.patch(5, body);
    expect(result.isOk, isTrue);
    final data = sent!['data'] as Map<String, dynamic>;
    expect(data['idStatus'], 4);
    expect(data['idStatusEsp'], 401);
  });

  test('updateGestion without idReg returns Err (no silent OK)', () async {
    final repo = OportunidadesAppRepository(
      container: CrmApiContainer(
        const ApiConfig(baseUrl: 'http://test'),
      ),
    );
    final r = await repo.updateGestion(
      row(status: TestStatus.analisis, idReg: null),
    );
    expect(r.isError, isTrue);
  });
}
