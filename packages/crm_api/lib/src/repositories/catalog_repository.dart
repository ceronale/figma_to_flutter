import '../core/fetch_all_pages.dart';
import '../core/page_query.dart';
import '../core/result.dart';
import '../models/dtos.dart';
import '../models/oficial_dto.dart';
import '../services/catalog_api.dart';

/// Source of truth for dimension catalogs.
///
/// Cada catálogo se trae completo (todas las páginas, sin truncar a 100) y se
/// cachea en memoria hasta `clearCache()` o `force: true`.
class CatalogRepository {
  CatalogRepository({required CatalogApi api}) : _api = api;

  final CatalogApi _api;

  final Map<String, List<Object>> _cache = {};

  /// Oficial con ese correo (sin distinguir mayúsculas ni espacios), o
  /// null si no existe en dim-oficiales. No usa caché: es validación de
  /// acceso y debe reflejar el estado actual del directorio.
  Future<Result<OficialDto?>> findOficialByCorreo(String correo) async {
    final wanted = correo.trim().toLowerCase();
    if (wanted.isEmpty) return const Ok(null);
    final result = await fetchAllPages<OficialDto>(
      fetchPage: (q) => _api.listOficiales(page: q),
    );
    return result.when(
      ok: (items) {
        for (final o in items) {
          if (o.correo.trim().toLowerCase() == wanted) return Ok(o);
        }
        return const Ok(null);
      },
      err: Err.new,
    );
  }

  Future<Result<List<DimItemDto>>> getAcciones({bool force = false}) =>
      _load('acciones', _api.listAcciones, force);

  Future<Result<List<DimItemDto>>> getStatus({bool force = false}) =>
      _load('status', _api.listStatus, force);

  Future<Result<List<DimItemDto>>> getTiposContacto({bool force = false}) =>
      _load('tiposContacto', _api.listTiposContacto, force);

  Future<Result<List<DimItemDto>>> getGruposEconomicos({bool force = false}) =>
      _load('grupos', _api.listGruposEconomicos, force);

  Future<Result<List<DimItemDto>>> getStatusEspecificos({
    bool force = false,
  }) =>
      _load('statusEsp', _api.listStatusEspecificos, force);

  Future<Result<List<StatusAccionTernaDto>>> getStatusAccionComercial({
    bool force = false,
  }) =>
      _load('statusTernas', _api.listStatusAccionComercial, force);

  Future<Result<List<T>>> _load<T extends Object>(
    String key,
    Future<Result<PageResult<T>>> Function({PageQuery page}) fetch,
    bool force,
  ) async {
    final cached = _cache[key];
    if (!force && cached != null) return Ok(cached.cast<T>());

    final result = await fetchAllPages<T>(
      fetchPage: (q) => fetch(page: q),
    );
    return result.when(
      ok: (items) {
        _cache[key] = items;
        return Ok(items);
      },
      err: Err.new,
    );
  }

  void clearCache() => _cache.clear();
}
