import '../core/page_query.dart';
import '../core/result.dart';
import '../models/dtos.dart';
import '../models/oficial_dto.dart';
import '../models/envelope.dart';
import 'api_client.dart';

/// Catálogos (dims) — solo GET.
class CatalogApi {
  CatalogApi(this._client);

  final ApiClient _client;

  /// Directorio de oficiales (carnet + correo).
  Future<Result<PageResult<OficialDto>>> listOficiales({
    PageQuery page = const PageQuery(limit: 100),
  }) async {
    final result = await _client.get<List<OficialDto>>(
      '/dim-oficiales',
      query: page.toQuery(),
      mapData: (raw) {
        if (raw is! List) return const <OficialDto>[];
        return [
          for (final e in raw)
            if (e is Map<String, dynamic>)
              if (OficialDto.tryParse(e) case final o?) o,
        ];
      },
    );
    return result.when(
      ok: (s) => Ok(pageFromSuccess(s)),
      err: Err.new,
    );
  }

  Future<Result<PageResult<DimItemDto>>> listAcciones({
    PageQuery page = const PageQuery(limit: 100),
  }) =>
      _list(
        '/dim-acciones-comerciales',
        page,
        DimItemDto.fromAccion,
      );

  Future<Result<PageResult<DimItemDto>>> listStatus({
    PageQuery page = const PageQuery(limit: 100),
  }) =>
      _list('/dim-status', page, DimItemDto.fromStatus);

  Future<Result<PageResult<DimItemDto>>> listTiposContacto({
    PageQuery page = const PageQuery(limit: 100),
  }) =>
      _list('/dim-tipos-contacto', page, DimItemDto.fromTipoContacto);

  Future<Result<PageResult<DimItemDto>>> listGruposEconomicos({
    PageQuery page = const PageQuery(limit: 100),
  }) =>
      _list('/dim-grupos-economicos', page, DimItemDto.fromGrupo);

  Future<Result<PageResult<DimItemDto>>> listStatusEspecificos({
    PageQuery page = const PageQuery(limit: 100),
  }) =>
      _list('/dim-status-especificos', page, DimItemDto.fromStatusEsp);

  Future<Result<PageResult<StatusAccionTernaDto>>> listStatusAccionComercial({
    PageQuery page = const PageQuery(limit: 100),
  }) async {
    final result = await _client.get<List<StatusAccionTernaDto>>(
      '/dim-status-accion-comercial',
      query: page.toQuery(),
      mapData: (raw) {
        if (raw is! List) return const <StatusAccionTernaDto>[];
        return [
          for (final e in raw)
            if (e is Map<String, dynamic>) StatusAccionTernaDto.fromJson(e),
        ];
      },
    );
    return result.when(
      ok: (s) => Ok(pageFromSuccess(s)),
      err: Err.new,
    );
  }

  Future<Result<PageResult<DimItemDto>>> _list(
    String path,
    PageQuery page,
    DimItemDto Function(Map<String, dynamic>) mapItem,
  ) async {
    final result = await _client.get<List<DimItemDto>>(
      path,
      query: page.toQuery(),
      mapData: (raw) {
        if (raw is! List) return const <DimItemDto>[];
        return [
          for (final e in raw)
            if (e is Map<String, dynamic>) mapItem(e),
        ];
      },
    );
    return result.when(
      ok: (s) => Ok(pageFromSuccess(s)),
      err: Err.new,
    );
  }
}
