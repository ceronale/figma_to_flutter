import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../config/api_config.dart';
import '../config/session.dart';
import '../core/api_exception.dart';
import '../core/result.dart';
import '../models/envelope.dart';

/// Stateless HTTP service — única puerta al API (Flutter architecture guide).
class ApiClient {
  ApiClient({
    required ApiConfig config,
    SessionProvider? session,
    http.Client? httpClient,
    Uuid? uuid,
  })  : _config = config,
        session = session ?? ConfigSessionProvider(),
        _http = httpClient ?? http.Client(),
        _uuid = uuid ?? const Uuid();

  final ApiConfig _config;
  final http.Client _http;
  final Uuid _uuid;

  ApiConfig get config => _config;

  /// Sesión vigente (credencial + oficial); se lee en cada petición.
  final SessionProvider session;

  void close() => _http.close();

  InfoMsg buildInfoMsg({String? userId}) => InfoMsg(
        id: _uuid.v4(),
        timestamp: DateTime.now().toUtc().toIso8601String(),
        canal: _config.canal,
        appId: _config.appId,
        userId: userId ?? session.current.userId,
      );

  Future<Result<ApiSuccess<T>>> get<T>(
    String path, {
    Map<String, String>? query,
    required T Function(Object? raw) mapData,
  }) =>
      _send(
        'GET',
        path,
        query: query,
        mapData: mapData,
      );

  Future<Result<ApiSuccess<T>>> post<T>(
    String path, {
    required Map<String, dynamic> data,
    Map<String, String>? query,
    required T Function(Object? raw) mapData,
  }) =>
      _send(
        'POST',
        path,
        query: query,
        body: {
          'infoMsg': buildInfoMsg().toJson(),
          'data': data,
        },
        mapData: mapData,
      );

  Future<Result<ApiSuccess<T>>> put<T>(
    String path, {
    required Map<String, dynamic> data,
    required T Function(Object? raw) mapData,
  }) =>
      _send(
        'PUT',
        path,
        body: {
          'infoMsg': buildInfoMsg().toJson(),
          'data': data,
        },
        mapData: mapData,
      );

  Future<Result<ApiSuccess<T>>> patch<T>(
    String path, {
    required Map<String, dynamic> data,
    Map<String, String>? query,
    required T Function(Object? raw) mapData,
  }) =>
      _send(
        'PATCH',
        path,
        query: query,
        body: {
          'infoMsg': buildInfoMsg().toJson(),
          'data': data,
        },
        mapData: mapData,
      );

  Future<Result<ApiSuccess<T>>> _send<T>(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    required T Function(Object? raw) mapData,
    int retries = 2,
  }) async {
    final uri = Uri.parse('${_config.baseUrl}$path').replace(
      queryParameters: query == null || query.isEmpty ? null : query,
    );
    final canRetry = method == 'GET';
    var attempt = 0;
    var reauthTried = false;
    while (true) {
      // La credencial se lee en cada intento: puede haberse renovado.
      final s = session;
      if (s is RefreshableSession) await s.refresh();
      final headers = <String, String>{
        'Accept': 'application/json',
        if (body != null) 'Content-Type': 'application/json',
        if (s.current.hasAuth) 'Authorization': s.current.authorization,
      };
      try {
        final response = await _request(
          method,
          uri,
          headers: headers,
          body: body == null ? null : jsonEncode(body),
        ).timeout(_config.timeout);

        // El cuerpo puede no ser JSON (HTML de un proxy, texto): el status
        // HTTP manda, así un 401/5xx en HTML se trata como tal.
        var bodyDecoded = true;
        Object? raw;
        try {
          raw = _tryDecode(response.body);
        } catch (_) {
          bodyDecoded = false;
        }
        if (response.statusCode >= 200 && response.statusCode < 300) {
          // 204 / cuerpo vacío: la operación se aplicó, no hay sobre que leer.
          if (response.statusCode == 204 || response.body.trim().isEmpty) {
            return Ok(_emptySuccess(mapData));
          }
          if (!bodyDecoded) {
            return const Err(DecodeFailure('Respuesta no es JSON'));
          }
          final map = decodeJsonObject(raw);
          return Ok(parseSuccess(map, mapData));
        }
        if (response.statusCode == 401 && s is RefreshableSession) {
          // Token vencido: una renovación forzada y un único reintento.
          if (!reauthTried) {
            reauthTried = true;
            await s.refresh(force: true);
            if (s.current.hasAuth) continue;
          }
          s.onUnauthorized();
        }
        if (canRetry &&
            (response.statusCode >= 500 || response.statusCode == 429) &&
            attempt < retries) {
          attempt++;
          await Future<void>.delayed(Duration(milliseconds: 250 * attempt));
          continue;
        }
        try {
          throwFromErrorBody(response.statusCode, raw);
        } on ApiException catch (e) {
          return Err(e);
        }
      } on TimeoutException {
        if (!canRetry || attempt >= retries) {
          return const Err(NetworkFailure('Timeout al contactar la API'));
        }
      } on http.ClientException catch (e) {
        if (!canRetry || attempt >= retries) {
          return Err(NetworkFailure(e.message));
        }
      } on ApiException catch (e) {
        return Err(e);
      } catch (e) {
        return Err(DecodeFailure(e.toString()));
      }
      attempt++;
      await Future<void>.delayed(Duration(milliseconds: 250 * attempt));
    }
  }

  Future<http.Response> _request(
    String method,
    Uri uri, {
    required Map<String, String> headers,
    String? body,
  }) {
    switch (method) {
      case 'GET':
        return _http.get(uri, headers: headers);
      case 'POST':
        return _http.post(uri, headers: headers, body: body);
      case 'PUT':
        return _http.put(uri, headers: headers, body: body);
      case 'PATCH':
        return _http.patch(uri, headers: headers, body: body);
      default:
        throw ArgumentError('Unsupported method $method');
    }
  }

  /// Éxito sin cuerpo (204): sobre sintético; `mapData(null)` decide si ese
  /// endpoint tolera la ausencia de `data`.
  ApiSuccess<T> _emptySuccess<T>(T Function(Object? raw) mapData) => ApiSuccess(
        infoMsg: buildInfoMsg(),
        code: 0,
        message: '',
        data: mapData(null),
      );

  Object? _tryDecode(String body) {
    if (body.trim().isEmpty) return null;
    return jsonDecode(body);
  }
}
