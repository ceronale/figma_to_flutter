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
      idAccionComerc: 1,
      idStatus: idStatus,
      idStatusEsp: idStatusEsp,
    );

void main() {
  group('status change → PATCH body', () {
    final cases = <(OpportunityStatus from, int fromId, int fromEsp,
        OpportunityStatus to, int toId, int toEsp)>[
      (
        OpportunityStatus.prospecto,
        1,
        101,
        OpportunityStatus.enAnalisis,
        2,
        201,
      ),
      (
        OpportunityStatus.enAnalisis,
        2,
        201,
        OpportunityStatus.prospecto,
        1,
        101,
      ),
      (
        OpportunityStatus.enAnalisis,
        2,
        201,
        OpportunityStatus.logrado,
        3,
        301,
      ),
      (
        OpportunityStatus.logrado,
        3,
        301,
        OpportunityStatus.enAnalisis,
        2,
        201,
      ),
    ];

    for (final c in cases) {
      final (from, fromId, fromEsp, to, toId, toEsp) = c;
      test('${from.label} → ${to.label} sends idStatus=$toId esp=$toEsp', () {
        final before =
            row(status: from, idStatus: fromId, idStatusEsp: fromEsp);
        final after = before.copyWith(status: to);
        final body = patchFromOpportunity(after).toJson();
        expect(body['idStatus'], toId);
        expect(body['idStatusEsp'], toEsp);
      });
    }

    test('null idStatus must NOT reuse stale esp (regression 422)', () {
      final body = patchFromOpportunity(
        row(
          status: OpportunityStatus.logrado,
          idStatus: null,
          idStatusEsp: 201,
        ),
      ).toJson();
      expect(body['idStatus'], 3);
      expect(body['idStatusEsp'], 301);
    });

    test('unchanged status keeps existing esp', () {
      final body = patchFromOpportunity(
        row(
          status: OpportunityStatus.enAnalisis,
          idStatus: 2,
          idStatusEsp: 202,
        ),
      ).toJson();
      expect(body['idStatus'], 2);
      expect(body['idStatusEsp'], 202);
    });

    test('default esp pairs match dim-status-especificos (1-101,2-201,3-301)',
        () {
      const allowed = {'1-101', '2-201', '3-301'};
      for (final s in OpportunityStatusLabel.apiStatuses) {
        final pair =
            '${statusIdFromUi(s)}-${statusEspIdFromUi(s)}';
        expect(allowed.contains(pair), isTrue, reason: '$s → $pair');
      }
    });
  });

  test('FormularioApi PATCH envelope always has idStatusEsp', () async {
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
    final after = row(
      status: OpportunityStatus.prospecto,
      idStatus: 1,
      idStatusEsp: 101,
    ).copyWith(status: OpportunityStatus.enAnalisis);

    final result = await api.patch(5, patchFromOpportunity(after));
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
