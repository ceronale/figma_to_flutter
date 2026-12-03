import 'package:crm_api/crm_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FormularioPatchRequest always sends idStatusEsp with idStatus', () {
    final json = const FormularioPatchRequest(
      idStatus: 2,
      nomContacto: 'Marta Rivas',
      coment: 'PATCH ok agent',
      mtoOport: '121000.0',
    ).toJson();

    expect(json['idStatus'], 2);
    expect(json.containsKey('idStatusEsp'), isTrue);
    expect(json['idStatusEsp'], 2);
    expect(json['nomContacto'], 'Marta Rivas');
  });

  test('explicit idStatusEsp is preserved (logrado → esp 4)', () {
    final json = const FormularioPatchRequest(
      idStatus: 3,
      idStatusEsp: 4,
    ).toJson();

    expect(json['idStatus'], 3);
    expect(json['idStatusEsp'], 4);
  });
}
