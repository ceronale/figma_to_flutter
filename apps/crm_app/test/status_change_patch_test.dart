import 'dart:convert';

import 'package:crm_api/crm_api.dart';
import 'package:crm_app/data/mappers/seguimiento_mapper.dart';
import 'package:crm_app/data/repositories/oportunidades_app_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ui/ui.dart';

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
    test('Por Contactar → En Proceso (acción 1) → esp 201', () {
      final before = row(
        status: OpportunityStatus.prospecto,
        idStatus: 1,
        idStatusEsp: 101,
      );
      final after = before.copyWith(status: OpportunityStatus.enAnalisis);
      final body = patchFromOpportunity(after, before: before).toJson();
      expect(body['idStatus'], 2);
      expect(body['idStatusEsp'], 201);
    });

    test('En Proceso → Por Contactar (acción 1) → esp 101', () {
      final before = row(
        status: OpportunityStatus.enAnalisis,
        idStatus: 2,
        idStatusEsp: 201,
      );
      final after = before.copyWith(status: OpportunityStatus.prospecto);
      final body = patchFromOpportunity(after, before: before).toJson();
      expect(body['idStatus'], 1);
      expect(body['idStatusEsp'], 101);
    });

    test('acción 3 → Negocio Logrado usa esp 301', () {
      final before = row(
        status: OpportunityStatus.prospecto,
        idStatus: 1,
        idStatusEsp: 101,
        idAccionComerc: 3,
      );
      final after = before.copyWith(status: OpportunityStatus.logrado);
      final body = patchFromOpportunity(after, before: before).toJson();
      expect(body['idStatus'], 3);
      expect(body['idStatusEsp'], 301);
    });

    test('unchanged status omits idStatus/idStatusEsp (solo meta)', () {
      final before = row(
        status: OpportunityStatus.enAnalisis,
        idStatus: 2,
        idStatusEsp: 201,
      );
      final after = before.copyWith(comments: 'nuevo comentario');
      final body = patchFromOpportunity(after, before: before).toJson();
      expect(body.containsKey('idStatus'), isFalse);
      expect(body.containsKey('idStatusEsp'), isFalse);
      expect(body['coment'], 'nuevo comentario');
    });

    test('solo cambia Status Esp → PATCH manda idStatus + idStatusEsp', () {
      final before = row(
        status: OpportunityStatus.prospecto,
        idStatus: 1,
        idStatusEsp: 101,
      );
      final after = before.copyWith(idStatusEsp: 102);
      final body = patchFromOpportunity(after, before: before).toJson();
      expect(body['idStatus'], 1);
      expect(body['idStatusEsp'], 102);
    });

    test('cambio de status usa esp elegido en UI si viene', () {
      final before = row(
        status: OpportunityStatus.prospecto,
        idStatus: 1,
        idStatusEsp: 101,
      );
      final after = before.copyWith(
        status: OpportunityStatus.enAnalisis,
        idStatusEsp: 202,
      );
      final body = patchFromOpportunity(after, before: before).toJson();
      expect(body['idStatus'], 2);
      expect(body['idStatusEsp'], 202);
    });

    test('resolveIdStatusEsp respects acción 2 → 202', () {
      expect(
        resolveIdStatusEsp(idStatus: 2, idAccionComerc: 2),
        202,
      );
    });

    test('default esp pairs match dim-status-especificos (1-101,2-201,3-301)',
        () {
      const allowed = {'1-101', '2-201', '3-301'};
      for (final s in OpportunityStatusLabel.apiStatuses) {
        final pair = '${statusIdFromUi(s)}-${statusEspIdFromUi(s)}';
        expect(allowed.contains(pair), isTrue, reason: '$s → $pair');
      }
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
            'idStatus': 2,
            'idStatusEsp': 201,
            'nomContacto': 'Luis',
            'coment': 'c',
            'mtoOport': '1',
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final client = ApiClient(
      config: const ApiConfig(),
      httpClient: mock,
    );
    final api = FormularioApi(client);
    final before = row(
      status: OpportunityStatus.prospecto,
      idStatus: 1,
      idStatusEsp: 101,
    );
    final after = before.copyWith(status: OpportunityStatus.enAnalisis);

    final result =
        await api.patch(5, patchFromOpportunity(after, before: before));
    expect(result.isOk, isTrue);
    final data = sent!['data'] as Map<String, dynamic>;
    expect(data['idStatus'], 2);
    expect(data['idStatusEsp'], 201);
    client.close();
  });

  test('updateGestion without idReg returns Err (no silent OK)', () async {
    final repo = OportunidadesAppRepository(
      container: CrmApiContainer(const ApiConfig()),
    );
    final r = await repo.updateGestion(
      row(status: OpportunityStatus.enAnalisis, idReg: null),
    );
    expect(r.isError, isTrue);
    expect(r.errorOrNull.toString(), contains('idReg'));
  });
}
