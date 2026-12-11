import '../core/api_exception.dart';
import '../core/json_read.dart';
import '../core/page_query.dart';

class InfoMsg {
  const InfoMsg({
    required this.id,
    required this.timestamp,
    required this.canal,
    required this.appId,
    required this.userId,
  });

  final String id;
  final String timestamp;
  final String canal;
  final String appId;
  final String? userId;

  factory InfoMsg.fromJson(Map<String, dynamic> json) => InfoMsg(
        id: jsonStr(json['id']) ?? '',
        timestamp: jsonStr(json['timestamp']) ?? '',
        canal: jsonStr(json['canal']) ?? '',
        appId: jsonStr(json['appId']) ?? '',
        userId: jsonStr(json['userId']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp,
        'canal': canal,
        'appId': appId,
        'userId': userId,
      };
}

class Meta {
  const Meta({
    required this.page,
    required this.limit,
    required this.totalRecords,
    required this.totalPages,
  });

  final int page;
  final int limit;
  final int totalRecords;
  final int totalPages;

  factory Meta.fromJson(Map<String, dynamic> json) => Meta(
        page: jsonInt(json['page']) ?? 1,
        limit: jsonInt(json['limit']) ?? 0,
        totalRecords: jsonInt(json['totalRecords']) ?? 0,
        totalPages: jsonInt(json['totalPages']) ?? 1,
      );
}

class ApiSuccess<T> {
  const ApiSuccess({
    required this.infoMsg,
    required this.code,
    required this.message,
    required this.data,
    this.meta,
  });

  final InfoMsg infoMsg;
  final int code;
  final String message;
  final T data;
  final Meta? meta;
}

Map<String, dynamic> decodeJsonObject(Object? raw) {
  if (raw is! Map<String, dynamic>) {
    throw const DecodeFailure('Expected JSON object');
  }
  return raw;
}

ApiSuccess<T> parseSuccess<T>(
  Map<String, dynamic> json,
  T Function(Object? raw) mapData,
) {
  final code = jsonInt(json['code']) ?? -1;
  if (code != 0) {
    throw BusinessFailure(
      jsonStr(json['message']) ?? 'Error de negocio',
      code: code,
    );
  }
  final infoRaw = json['infoMsg'];
  if (infoRaw is! Map<String, dynamic>) {
    throw const DecodeFailure('Missing infoMsg');
  }
  final metaRaw = json['meta'];
  return ApiSuccess(
    infoMsg: InfoMsg.fromJson(infoRaw),
    code: code,
    message: jsonStr(json['message']) ?? '',
    data: mapData(json['data']),
    meta: metaRaw is Map<String, dynamic> ? Meta.fromJson(metaRaw) : null,
  );
}

PageResult<T> pageFromSuccess<T>(ApiSuccess<List<T>> success) {
  final meta = success.meta;
  return PageResult(
    items: success.data,
    page: meta?.page ?? 1,
    limit: meta?.limit ?? success.data.length,
    totalRecords: meta?.totalRecords ?? success.data.length,
    totalPages: meta?.totalPages ?? 1,
  );
}

Never throwFromErrorBody(int statusCode, Object? raw) {
  if (raw is Map<String, dynamic>) {
    final errorsRaw = raw['errors'];
    final fields = <ApiFieldError>[];
    if (errorsRaw is List) {
      for (final e in errorsRaw) {
        if (e is Map<String, dynamic>) {
          fields.add(
            ApiFieldError(
              field: jsonStr(e['field']),
              error: jsonStr(e['error']) ?? 'Error',
              code: jsonInt(e['code']),
            ),
          );
        }
      }
    }
    final message = jsonStr(raw['error']) ??
        (fields.isNotEmpty
            ? fields.first.error
            : _defaultHttpMessage(statusCode));
    throw HttpFailure(message, statusCode: statusCode, fieldErrors: fields);
  }
  throw HttpFailure(_defaultHttpMessage(statusCode), statusCode: statusCode);
}

String _defaultHttpMessage(int statusCode) => statusCode == 429
    ? 'Demasiadas solicitudes. Espera unos segundos e inténtalo de nuevo.'
    : 'Error HTTP $statusCode';
