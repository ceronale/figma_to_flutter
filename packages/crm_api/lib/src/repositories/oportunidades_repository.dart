import '../core/fetch_all_pages.dart';
import '../core/page_query.dart';
import '../core/result.dart';
import '../models/dtos.dart';
import '../services/oficial_api.dart';

/// Source of truth for negocios / seguimiento.
class OportunidadesRepository {
  OportunidadesRepository({required OficialApi api}) : _api = api;

  final OficialApi _api;

  Future<Result<PageResult<SeguimientoClienteDto>>> listSeguimiento({
    PageQuery page = const PageQuery(limit: 20),
  }) =>
      _api.listSeguimiento(page: page);

  /// Fuente preferida para negocios: incluye MANUAL + MASIVA.
  Future<Result<PageResult<SeguimientoClienteDto>>> listGestiones({
    PageQuery page = const PageQuery(limit: 100),
  }) =>
      _api.listGestiones(page: page);

  /// Todas las gestiones del oficial (recorre `page` hasta agotar `meta`).
  Future<Result<List<SeguimientoClienteDto>>> listAllGestiones() =>
      fetchAllPages(fetchPage: (q) => listGestiones(page: q));

  Future<Result<PageResult<SeguimientoClienteDto>>> listOportunidades({
    PageQuery page = const PageQuery(limit: 20),
  }) =>
      _api.listOportunidades(page: page);

  Future<Result<RegistroProspectoResult>> addProspecto(
    RegistroProspectoRequest request,
  ) =>
      _api.registrarProspecto(request);
}
