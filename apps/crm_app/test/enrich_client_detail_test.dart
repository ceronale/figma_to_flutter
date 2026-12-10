import 'dart:convert';

import 'package:crm_api/crm_api.dart';
import 'package:crm_app/data/repositories/oportunidades_app_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ui/ui.dart';
import 'support/status_samples.dart';

void main() {
  test('enrichClientDetail fills Información from contactos + dim tipo',
      () async {
    final mock = MockClient((request) async {
      final path = request.url.path;
      Map<String, dynamic> envelope(List<Map<String, dynamic>> data) => {
            'infoMsg': {
              'id': 't',
              'timestamp': '2026-12-04T00:00:00Z',
              'canal': 'API',
              'appId': 'sistematica-appl',
              'userId': null,
            },
            'code': 0,
            'message': 'ok',
            'meta': {
              'page': 1,
              'limit': 50,
              'totalRecords': data.length,
              'totalPages': 1,
            },
            'data': data,
          };

      if (path.contains('cliente-contactos')) {
        return http.Response(
          jsonEncode(envelope([
            {
              'idClte': 'J301112223',
              'nomRelac': 'Marta Rivas',
              'tipoContacto': 'Correo',
              'categContacto': 'Decisor',
              'categContactoDet': 'marta.rivas@example.com',
              'tipoRel': 'Representante',
            },
          ])),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path.contains('posiciones-diarias')) {
        return http.Response(
          jsonEncode(envelope([
            {
              'idClte': 'J301112223',
              'codTipoProduc': 'CTA',
              'balance': 'Acreedor',
              'saldoBs': '420000.0',
              'saldoUsd': '5200.0',
              'fchUltActualiz': '2026-11-28',
            },
            {
              'idClte': 'J301112223',
              'codTipoProduc': 'CRED',
              'balance': 'Deudor',
              'saldoBs': '80000.0',
              'saldoUsd': '1000.0',
              'fchUltActualiz': '2026-11-28',
            },
          ])),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path.contains('cliente-productos')) {
        return http.Response(
          jsonEncode(envelope([
            {
              'idClte': 'J301112223',
              'codTipoProduc': 'CTA',
              'nomProduc': 'Cuenta corriente',
            },
            {
              'idClte': 'J301112223',
              'codTipoProduc': 'CRED',
              'nomProduc': 'Linea comercial',
            },
          ])),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path.endsWith('/clientes') || path.contains('/clientes')) {
        return http.Response(
          jsonEncode(envelope([
            {
              'idClte': 'J301112223',
              'nomClte': 'Alimentos del Centro C.A.',
              'codGrupo': '1323132',
              'descripCodSeg': 'Empresas',
            },
          ])),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path.contains('dim-tipos-contacto')) {
        return http.Response(
          jsonEncode(envelope([
            {
              'idTipoContacto': 1,
              'descripTipoContacto': 'Presencial',
            },
          ])),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path.contains('dim-grupos') || path.contains('grupos-economicos')) {
        return http.Response(
          jsonEncode(envelope([
            {'codGrupo': '1323132', 'nomGrupo': 'Grupo Prueba 9 - Alimentos'},
          ])),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('not found $path', 404);
    });

    final container = CrmApiContainer(
      const ApiConfig(baseUrl: 'http://test'),
      client: ApiClient(
        config: const ApiConfig(baseUrl: 'http://test'),
        httpClient: mock,
      ),
    );
    final repo = OportunidadesAppRepository(container: container);

    // gestiones no manda tipoContacto/sector/grupo — solo idTipoContacto.
    final base = Opportunity(
      campaignDate: '18/11/2026',
      clientName: 'Alimentos',
      clientId: 'J301112223',
      product: 'Incrementar saldo',
      status: TestStatus.analisis,
      sector: '',
      economicGroup: '',
      lastManagementDate: '18/11/2026',
      companyContact: 'Marta Rivas',
      contactType: '',
      idReg: 1,
      idTipoContacto: 1,
      idStatus: 2,
    );

    final result = await repo.enrichClientDetail(base);
    expect(result.isOk, isTrue);
    final row = result.valueOrNull!;
    expect(row.contactType, 'Presencial'); // dim, no "Correo" del satélite
    expect(row.contactCategory, 'Decisor');
    expect(row.categoryDetail, 'marta.rivas@example.com');
    expect(row.relationshipType, 'Representante');
    expect(row.sector, 'Empresas');
    expect(row.economicGroup, 'Grupo Prueba 9 - Alimentos');
    expect(row.bankProducts.length, 2);
    expect(row.bankProducts[0].name, 'Cuenta corriente');
    expect(row.bankProducts[0].accountNumber, isEmpty);
    expect(row.bankProducts[1].name, 'Linea comercial');
    expect(row.bankProducts[0].name, isNot(row.bankProducts[0].accountNumber));
    container.dispose();
  });
}
