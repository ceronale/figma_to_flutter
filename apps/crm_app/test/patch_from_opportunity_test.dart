import 'package:crm_app/data/mappers/seguimiento_mapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';
import 'support/status_samples.dart';

void main() {
  Opportunity row({
    required OpportunityStatus status,
    int? idStatus,
    int? idStatusEsp,
  }) =>
      Opportunity(
        campaignDate: '01/11/2026',
        clientName: 'Marta',
        clientId: 'J-30111222-3',
        product: 'Crédito',
        status: status,
        sector: '',
        economicGroup: '',
        lastManagementDate: '',
        companyContact: 'Marta Rivas',
        comments: 'x',
        amountAchieved: '1',
        idReg: 1,
        idStatus: idStatus,
        idStatusEsp: idStatusEsp,
      );

  test('statusFromApi usa id y label que manda la API (sin tabla local)', () {
    final s = statusFromApi(idStatus: 42, label: 'Estatus nuevo de la BD');
    expect(s.id, 42);
    expect(s.label, 'Estatus nuevo de la BD');
  });

  test('igualdad de estatus por id', () {
    expect(
      statusFromApi(idStatus: 4, label: 'Análisis'),
      statusFromApi(idStatus: 4, label: 'Otro nombre'),
    );
  });
  test('estatus igual → no manda idStatus/idStatusEsp', () {
    final body = patchFromOpportunity(
      row(
        status: TestStatus.analisis,
        idStatus: 4,
        idStatusEsp: 401,
      ),
    ).toJson();
    expect(body.containsKey('idStatus'), isFalse);
    expect(body.containsKey('idStatusEsp'), isFalse);
  });

  test('cambio de estatus → manda idStatus + esp elegido en UI', () {
    final before = row(
      status: TestStatus.captacion,
      idStatus: 1,
      idStatusEsp: 101,
    );
    final after = before.copyWith(
      status: TestStatus.analisis,
      idAccionComerc: 1,
      idStatusEsp: 401,
    );
    final body = patchFromOpportunity(after, before: before).toJson();
    expect(body['idStatus'], 4);
    expect(body['idStatusEsp'], 401);
  });

  test('el monto se envía como decimal con punto (12,5 no se vuelve 125)', () {
    String? sent(String amount) => patchFromOpportunity(
          row(status: TestStatus.analisis, idStatus: 4, idStatusEsp: 401)
              .copyWith(amountAchieved: amount),
        ).mtoOport;

    expect(sent('12,5'), '12.5');
    expect(sent('1.234,56'), '1234.56');
    expect(sent('100.50'), '100.50');
    expect(sent('  '), isNull);
    // Lo que no se puede interpretar se manda igual y la API valida.
    expect(sent('abc'), 'abc');
  });
}
