import '../core/page_query.dart';
import '../core/result.dart';
import '../models/dtos.dart';
import '../services/catalog_api.dart';

/// Source of truth for dimension catalogs.
class CatalogRepository {
  CatalogRepository({required CatalogApi api}) : _api = api;

  final CatalogApi _api;

  List<DimItemDto>? _acciones;
  List<DimItemDto>? _status;
  List<DimItemDto>? _tiposContacto;
  List<DimItemDto>? _grupos;
  List<DimItemDto>? _statusEsp;
  List<StatusAccionTernaDto>? _statusTernas;

  Future<Result<List<DimItemDto>>> getAcciones({bool force = false}) async {
    if (!force && _acciones != null) return Ok(_acciones!);
    final r = await _api.listAcciones(page: const PageQuery(limit: 100));
    return r.when(
      ok: (page) {
        _acciones = page.items;
        return Ok(page.items);
      },
      err: Err.new,
    );
  }

  Future<Result<List<DimItemDto>>> getStatus({bool force = false}) async {
    if (!force && _status != null) return Ok(_status!);
    final r = await _api.listStatus(page: const PageQuery(limit: 100));
    return r.when(
      ok: (page) {
        _status = page.items;
        return Ok(page.items);
      },
      err: Err.new,
    );
  }

  Future<Result<List<DimItemDto>>> getTiposContacto({bool force = false}) async {
    if (!force && _tiposContacto != null) return Ok(_tiposContacto!);
    final r = await _api.listTiposContacto(page: const PageQuery(limit: 100));
    return r.when(
      ok: (page) {
        _tiposContacto = page.items;
        return Ok(page.items);
      },
      err: Err.new,
    );
  }

  Future<Result<List<DimItemDto>>> getGruposEconomicos({
    bool force = false,
  }) async {
    if (!force && _grupos != null) return Ok(_grupos!);
    final r = await _api.listGruposEconomicos(page: const PageQuery(limit: 100));
    return r.when(
      ok: (page) {
        _grupos = page.items;
        return Ok(page.items);
      },
      err: Err.new,
    );
  }

  Future<Result<List<DimItemDto>>> getStatusEspecificos({
    bool force = false,
  }) async {
    if (!force && _statusEsp != null) return Ok(_statusEsp!);
    final r =
        await _api.listStatusEspecificos(page: const PageQuery(limit: 100));
    return r.when(
      ok: (page) {
        _statusEsp = page.items;
        return Ok(page.items);
      },
      err: Err.new,
    );
  }

  Future<Result<List<StatusAccionTernaDto>>> getStatusAccionComercial({
    bool force = false,
  }) async {
    if (!force && _statusTernas != null) return Ok(_statusTernas!);
    final r = await _api.listStatusAccionComercial(
      page: const PageQuery(limit: 100),
    );
    return r.when(
      ok: (page) {
        _statusTernas = page.items;
        return Ok(page.items);
      },
      err: Err.new,
    );
  }

  void clearCache() {
    _acciones = null;
    _status = null;
    _tiposContacto = null;
    _grupos = null;
    _statusEsp = null;
    _statusTernas = null;
  }
}
