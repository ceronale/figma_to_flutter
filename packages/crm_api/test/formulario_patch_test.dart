import 'package:crm_api/crm_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FormularioPatchRequest sends idStatus and idStatusEsp as given', () {
    final json = const FormularioPatchRequest(
      idStatus: 2,
      idStatusEsp: 77,
      nomContacto: 'Marta Rivas',
      coment: 'PATCH ok agent',
      mtoOport: '121000.0',
    ).toJson();

    expect(json['idStatus'], 2);
    expect(json['idStatusEsp'], 77);
    expect(json['nomContacto'], 'Marta Rivas');
  });

  test('no inventa idStatusEsp si no viene de la base de datos', () {
    final json = const FormularioPatchRequest(idStatus: 3).toJson();

    expect(json['idStatus'], 3);
    expect(json.containsKey('idStatusEsp'), isFalse);
  });

  test('meta-only no manda status', () {
    final json = const FormularioPatchRequest(coment: 'hola').toJson();

    expect(json.containsKey('idStatus'), isFalse);
    expect(json.containsKey('idStatusEsp'), isFalse);
  });
}
