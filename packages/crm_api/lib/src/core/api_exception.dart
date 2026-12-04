/// Typed failures from [ApiClient] / repositories.
sealed class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.fieldErrors = const []});

  final String message;
  final int? statusCode;
  final List<ApiFieldError> fieldErrors;

  /// Mensaje usable en UI (incluye primer error de campo si existe).
  String get userMessage {
    if (fieldErrors.isNotEmpty) {
      final f = fieldErrors.first;
      final field = (f.field ?? '').trim();
      if (field.isNotEmpty) return '$field: ${f.error}';
      return f.error;
    }
    return message;
  }

  @override
  String toString() => userMessage;
}

final class ApiFieldError {
  const ApiFieldError({this.field, required this.error, this.code});

  final String? field;
  final String error;
  final int? code;
}

final class NetworkFailure extends ApiException {
  const NetworkFailure(super.message, {super.statusCode});
}

final class HttpFailure extends ApiException {
  const HttpFailure(
    super.message, {
    required int statusCode,
    super.fieldErrors,
  }) : super(statusCode: statusCode);
}

final class BusinessFailure extends ApiException {
  const BusinessFailure(
    super.message, {
    required int code,
    super.fieldErrors,
  }) : super(statusCode: code);
}

final class DecodeFailure extends ApiException {
  const DecodeFailure(super.message);
}
