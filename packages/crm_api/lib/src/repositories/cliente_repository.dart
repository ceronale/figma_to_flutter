import '../core/fetch_all_pages.dart';
import '../core/page_query.dart';
import '../core/result.dart';
import '../models/dtos.dart';
import '../services/cliente_api.dart';

class ClienteRepository {
  ClienteRepository({required ClienteApi api}) : _api = api;

  final ClienteApi _api;

  Future<Result<PageResult<ClienteProductoDto>>> listProductos({
    required String idClte,
    PageQuery page = const PageQuery(limit: 50),
  }) =>
      _api.listProductos(idClte: idClte, page: page);

  Future<Result<List<ClienteProductoDto>>> listAllProductos({
    required String idClte,
  }) =>
      fetchAllPages(
        fetchPage: (q) => listProductos(idClte: idClte, page: q),
      );

  Future<Result<PageResult<PosicionDiariaDto>>> listPosiciones({
    required String idClte,
    PageQuery page = const PageQuery(limit: 50),
  }) =>
      _api.listPosiciones(idClte: idClte, page: page);

  Future<Result<List<PosicionDiariaDto>>> listAllPosiciones({
    required String idClte,
  }) =>
      fetchAllPages(
        fetchPage: (q) => listPosiciones(idClte: idClte, page: q),
      );

  Future<Result<PageResult<ClienteContactoDto>>> listContactos({
    required String idClte,
    PageQuery page = const PageQuery(limit: 50),
  }) =>
      _api.listContactos(idClte: idClte, page: page);

  Future<Result<List<ClienteContactoDto>>> listAllContactos({
    required String idClte,
  }) =>
      fetchAllPages(
        fetchPage: (q) => listContactos(idClte: idClte, page: q),
      );

  Future<Result<PageResult<ClienteResumenDto>>> listClientes({
    PageQuery page = const PageQuery(limit: 100),
    String? idClte,
    String? q,
  }) =>
      _api.listClientes(page: page, idClte: idClte, q: q);

  /// Cartera completa del oficial (todas las páginas).
  Future<Result<List<ClienteResumenDto>>> listAllClientes() =>
      fetchAllPages(fetchPage: (q) => listClientes(page: q));

  /// Existe en cartera/maestros (`GET /clientes?idClte=`).
  Future<Result<ClienteResumenDto?>> findByIdClte(String idClte) =>
      _api.findByIdClte(idClte);
}
