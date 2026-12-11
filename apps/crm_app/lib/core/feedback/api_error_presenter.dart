import 'package:crm_api/crm_api.dart';

/// Mensaje listo para mostrar al usuario (sin jerga técnica).
class ApiErrorMessage {
  const ApiErrorMessage({
    required this.title,
    required this.message,
    this.retryable = false,
  });

  final String title;
  final String message;

  /// Tiene sentido ofrecer "Reintentar" (red, timeout, servidor).
  final bool retryable;

  /// Una sola línea: para campos de texto/alertas sin título.
  String get oneLine => '$title. $message';

  @override
  String toString() => oneLine;
}

/// Traduce errores de la API (`ApiException`) a mensajes claros en español.
///
/// Función pura: no depende de la UI y se prueba por tipo de fallo.
abstract final class ApiErrorPresenter {
  static const _fieldLabels = <String, String>{
    'idClte': 'Cédula-RIF',
    'nomClte': 'Nombre del cliente',
    'idAccionComerc': 'Producto a ofrecer',
    'idTipoContacto': 'Tipo de contacto',
    'nomContacto': 'Nombre del contacto',
    'nombreContacto': 'Nombre del contacto',
    'coment': 'Comentario',
    'comentario': 'Comentario',
    'idStatus': 'Estatus',
    'idStatusEsp': 'Estatus esp',
    'codGrupo': 'Grupo económico',
    'carnetOficial': 'Oficial',
  };

  /// Etiqueta legible de un campo de la API (o el nombre original si no se
  /// conoce).
  static String fieldLabel(String field) => _fieldLabels[field.trim()] ?? field;

  static ApiErrorMessage present(Object? error, {String? fallback}) {
    if (error is! ApiException) {
      return ApiErrorMessage(
        title: 'Algo salió mal',
        message: fallback ?? 'Ocurrió un error inesperado. Inténtalo de nuevo.',
        retryable: true,
      );
    }

    if (error is NetworkFailure) {
      final timeout = error.message.toLowerCase().contains('timeout');
      return ApiErrorMessage(
        title: timeout ? 'El servidor tardó en responder' : 'Sin conexión',
        message: timeout
            ? 'La solicitud tardó demasiado. Inténtalo de nuevo en unos segundos.'
            : 'No pudimos comunicarnos con el servidor. Revisa tu red e inténtalo de nuevo.',
        retryable: true,
      );
    }

    if (error is DecodeFailure) {
      return const ApiErrorMessage(
        title: 'Respuesta inesperada',
        message:
            'El servidor respondió algo que no pudimos interpretar. Inténtalo de nuevo.',
        retryable: true,
      );
    }

    // Fallos de login/MSAL (BusinessFailure con detalle): no tapar el mensaje.
    if (error is BusinessFailure &&
        error.message.trim().isNotEmpty &&
        (error.message.contains('Microsoft') ||
            error.message.contains('invalid_client') ||
            error.message.contains('AADSTS'))) {
      return ApiErrorMessage(
        title: 'No se pudo iniciar sesión',
        message: error.message,
        retryable: true,
      );
    }

    final code = error.statusCode;
    switch (code) {
      case 401:
        return const ApiErrorMessage(
          title: 'Sesión no válida',
          message: 'Tu sesión expiró o no es válida. Vuelve a iniciar sesión.',
        );
      case 403:
        return const ApiErrorMessage(
          title: 'Sin permiso',
          message: 'No tienes permiso para realizar esta acción.',
        );
      case 404:
        return const ApiErrorMessage(
          title: 'No encontrado',
          message:
              'El registro ya no existe. Actualiza la lista e inténtalo de nuevo.',
        );
      case 429:
        return const ApiErrorMessage(
          title: 'Demasiadas solicitudes',
          message: 'Espera unos segundos e inténtalo de nuevo.',
          retryable: true,
        );
      case 409:
        return ApiErrorMessage(
          title: 'Conflicto',
          message: _detail(error) ?? 'Ya existe un registro con esos datos.',
        );
    }

    if (code != null && code >= 500) {
      return const ApiErrorMessage(
        title: 'Error del servidor',
        message:
            'El servidor tuvo un problema al procesar la solicitud. Inténtalo en unos minutos.',
        retryable: true,
      );
    }

    // 400 / 422 / reglas de negocio: el servidor dice qué dato está mal.
    final detail = _detail(error);
    return ApiErrorMessage(
      title: error.fieldErrors.isNotEmpty
          ? 'Revisa los datos'
          : 'No se pudo completar',
      message: detail ?? fallback ?? 'La solicitud no se pudo completar.',
    );
  }

  /// Primer error de campo con su etiqueta (y cuántos más hay), o el mensaje
  /// de la API si no trae campos.
  static String? _detail(ApiException error) {
    if (error.fieldErrors.isNotEmpty) {
      final first = error.fieldErrors.first;
      final field = (first.field ?? '').trim();
      final head =
          field.isEmpty ? first.error : '${fieldLabel(field)}: ${first.error}';
      final more = error.fieldErrors.length - 1;
      if (more <= 0) return head;
      return more == 1
          ? '$head (y 1 error más)'
          : '$head (y $more errores más)';
    }
    final msg = error.message.trim();
    return msg.isEmpty ? null : msg;
  }
}
