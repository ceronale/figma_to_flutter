import '../core/api_exception.dart';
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
        id: json['id'] as String,
        timestamp: json['timestamp'] as String,
        canal: json['canal'] as String,
        appId: json['appId'] as String,
        userId: json['userId'] as String?,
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
        page: (json['page'] as num).toInt(),
        limit: (json['limit'] as num).toInt(),
        totalRecords: (json['totalRecords'] as num).toInt(),
        totalPages: (json['totalPages'] as num).toInt(),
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
  final code = (json['code'] as num?)?.toInt() ?? -1;
  if (code != 0) {
    throw BusinessFailure(
      (json['message'] as String?) ?? 'Error de negocio',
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
    message: (json['message'] as String?) ?? '',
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
              field: e['field'] as String?,
              error: (e['error'] as String?) ?? 'Error',
              code: (e['code'] as num?)?.toInt(),
            ),
          );
        }
      }
    }
    final message = (raw['error'] as String?) ??
        (fields.isNotEmpty ? fields.first.error : 'Error HTTP $statusCode');
    throw HttpFailure(message, statusCode: statusCode, fieldErrors: fields);
  }
  throw HttpFailure('Error HTTP $statusCode', statusCode: statusCode);
}
