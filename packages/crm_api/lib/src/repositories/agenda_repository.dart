import '../core/fetch_all_pages.dart';
import '../core/page_query.dart';
import '../core/result.dart';
import '../models/dtos.dart';
import '../services/agenda_api.dart';

class AgendaRepository {
  AgendaRepository({required AgendaApi api}) : _api = api;

  final AgendaApi _api;

  Future<Result<PageResult<VisitaMensualDto>>> listVisitas({
    PageQuery page = const PageQuery(limit: 50),
    Map<String, String>? filters,
  }) =>
      _api.listVisitas(page: page, filters: filters);

  /// Todas las visitas (recorre páginas; filtros opcionales en cada GET).
  Future<Result<List<VisitaMensualDto>>> listAllVisitas({
    Map<String, String>? filters,
  }) =>
      fetchAllPages(
        fetchPage: (q) => listVisitas(page: q, filters: filters),
      );

  Future<Result<VisitaMensualDto>> createVisita(Map<String, dynamic> data) =>
      _api.createVisita(data);

  Future<Result<VisitaMensualDto>> patchVisita(
    int idVisita,
    Map<String, dynamic> data,
  ) =>
      _api.patchVisita(idVisita, data);
}
