import 'package:crm_api/crm_api.dart';
import 'package:crm_app/core/feedback/api_error_presenter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ApiErrorMessage present(Object e) => ApiErrorPresenter.present(e);

  test('sin red: reintentable y sin jerga técnica', () {
    final m = present(const NetworkFailure('ClientException: failed'));
    expect(m.title, 'Sin conexión');
    expect(m.message, isNot(contains('ClientException')));
    expect(m.retryable, isTrue);
  });

  test('timeout se distingue de la falta de red', () {
    final m = present(const NetworkFailure('Timeout al contactar la API'));
    expect(m.title, 'El servidor tardó en responder');
    expect(m.retryable, isTrue);
  });

  test('401 y 403', () {
    expect(
      present(const HttpFailure('x', statusCode: 401)).title,
      'Sesión no válida',
    );
    final forbidden = present(const HttpFailure('x', statusCode: 403));
    expect(forbidden.title, 'Sin permiso');
    expect(forbidden.retryable, isFalse);
  });

  test('404 pide actualizar la lista', () {
    final m = present(const HttpFailure('x', statusCode: 404));
    expect(m.title, 'No encontrado');
    expect(m.message, contains('Actualiza la lista'));
  });

  test('409 usa el detalle del servidor', () {
    final m = present(const HttpFailure('Ya existe ese RIF', statusCode: 409));
    expect(m.title, 'Conflicto');
    expect(m.message, 'Ya existe ese RIF');
  });

  test('422 con campos: etiqueta legible y conteo de errores restantes', () {
    final m = present(
      const HttpFailure(
        'Validación',
        statusCode: 422,
        fieldErrors: [
          ApiFieldError(field: 'idClte', error: 'formato inválido'),
          ApiFieldError(field: 'nomClte', error: 'requerido'),
          ApiFieldError(field: 'coment', error: 'muy largo'),
        ],
      ),
    );
    expect(m.title, 'Revisa los datos');
    expect(m.message, 'Cédula-RIF: formato inválido (y 2 errores más)');
    expect(m.retryable, isFalse);
  });

  test('regla de negocio: muestra el mensaje de la API', () {
    final m = present(const BusinessFailure('Cliente ya gestionado', code: 422));
    expect(m.title, 'No se pudo completar');
    expect(m.message, 'Cliente ya gestionado');
  });

  test('5xx: mensaje genérico reintentable, sin detalle técnico', () {
    final m = present(
      const HttpFailure('NullPointerException at x', statusCode: 500),
    );
    expect(m.title, 'Error del servidor');
    expect(m.message, isNot(contains('NullPointer')));
    expect(m.retryable, isTrue);
  });

  test('respuesta ilegible', () {
    final m = present(const DecodeFailure('Unexpected character'));
    expect(m.title, 'Respuesta inesperada');
    expect(m.message, isNot(contains('Unexpected')));
  });

  test('error desconocido usa el fallback', () {
    final m = ApiErrorPresenter.present(
      StateError('boom'),
      fallback: 'No se pudo guardar.',
    );
    expect(m.message, 'No se pudo guardar.');
    expect(m.message, isNot(contains('boom')));
  });

  test('fieldLabel conoce los campos del formulario y deja el resto igual', () {
    expect(ApiErrorPresenter.fieldLabel('idAccionComerc'), 'Producto a ofrecer');
    expect(ApiErrorPresenter.fieldLabel('otroCampo'), 'otroCampo');
  });
}