import 'package:crm_app/data/mappers/seguimiento_mapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/ui.dart';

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

  test('UI labels match dim-status', () {
    expect(OpportunityStatus.prospecto.label, 'Por Contactar');
    expect(OpportunityStatus.enAnalisis.label, 'En Proceso');
    expect(OpportunityStatus.logrado.label, 'Negocio Logrado');
  });

  test('apiStatuses son los 3 estados de producto (sin Completado)', () {
    expect(OpportunityStatusLabel.apiStatuses, [
      OpportunityStatus.prospecto,
      OpportunityStatus.enAnalisis,
      OpportunityStatus.logrado,
    ]);
  });

  test('idStatus 1–3 map a UI; 4 Completado/Cancelado → Por Contactar', () {
    expect(statusFromApi(idStatus: 1), OpportunityStatus.prospecto);
    expect(statusFromApi(idStatus: 2), OpportunityStatus.enAnalisis);
    expect(statusFromApi(idStatus: 3), OpportunityStatus.logrado);
    expect(statusFromApi(idStatus: 4), OpportunityStatus.prospecto);
    expect(
      statusFromApi(label: 'Completado'),
      OpportunityStatus.prospecto,
    );
  });

  test('estatus igual → no manda idStatus/idStatusEsp (solo por debajo si cambia)',
      () {
    final body = patchFromOpportunity(
      row(
        status: OpportunityStatus.enAnalisis,
        idStatus: 2,
        idStatusEsp: 3,
      ),
    ).toJson();
    expect(body.containsKey('idStatus'), isFalse);
    expect(body.containsKey('idStatusEsp'), isFalse);
  });

  test('cambio de estatus → cablea esp válido por debajo (201)', () {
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
}
