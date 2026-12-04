import '../core/page_query.dart';
import '../core/result.dart';
import '../models/dtos.dart';
import '../models/envelope.dart';
import 'api_client.dart';

class AgendaApi {
  AgendaApi(this._client);

  final ApiClient _client;

  Future<Result<PageResult<VisitaMensualDto>>> listVisitas({
    PageQuery page = const PageQuery(),
    Map<String, String>? filters,
  }) async {
    final result = await _client.get<List<VisitaMensualDto>>(
      '/visitas-mensuales',
      query: {
        ...page.toQuery(),
        ..._actorQuery(),
        ...?filters,
      },
      mapData: (raw) {
        if (raw is! List) return const <VisitaMensualDto>[];
        return [
          for (final e in raw)
            if (e is Map<String, dynamic>) VisitaMensualDto.fromJson(e),
        ];
      },
    );
    return result.when(
      ok: (s) => Ok(pageFromSuccess(s)),
      err: Err.new,
    );
  }

  Future<Result<VisitaMensualDto>> createVisita(
    Map<String, dynamic> data,
  ) async {
    final result = await _client.post<VisitaMensualDto>(
      '/visitas-mensuales',
      query: _actorQuery(),
      data: data,
      mapData: (raw) => VisitaMensualDto.fromJson(decodeJsonObject(raw)),
    );
    return result.when(
      ok: (s) => Ok(s.data),
      err: Err.new,
    );
  }

  Future<Result<VisitaMensualDto>> patchVisita(
    int idVisita,
    Map<String, dynamic> data,
  ) async {
    final result = await _client.patch<VisitaMensualDto>(
      '/visitas-mensuales/$idVisita',
      query: _actorQuery(),
      data: data,
      mapData: (raw) => VisitaMensualDto.fromJson(decodeJsonObject(raw)),
    );
    return result.when(
      ok: (s) => Ok(s.data),
      err: Err.new,
    );
  }

  Map<String, String> _actorQuery() => {
        if (_client.config.userId.trim().isNotEmpty)
          'correo': _client.config.userId.trim(),
        if (_client.config.carnetOficial.trim().isNotEmpty)
          'carnetOficial': _client.config.carnetOficial.trim(),
      };
}
