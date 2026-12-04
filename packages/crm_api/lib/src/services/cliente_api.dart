import '../core/page_query.dart';
import '../core/result.dart';
import '../models/dtos.dart';
import '../models/envelope.dart';
import 'api_client.dart';

/// Satélites de cliente (evitar GET /clientes/{id} con guiones — RN-068).
class ClienteApi {
  ClienteApi(this._client);

  final ApiClient _client;

  Future<Result<PageResult<ClienteProductoDto>>> listProductos({
    required String idClte,
    PageQuery page = const PageQuery(limit: 50),
  }) =>
      _list(
        '/cliente-productos',
        idClte,
        page,
        (m) => ClienteProductoDto.fromJson(m),
      );

  Future<Result<PageResult<PosicionDiariaDto>>> listPosiciones({
    required String idClte,
    PageQuery page = const PageQuery(limit: 50),
  }) =>
      _list(
        '/posiciones-diarias',
        idClte,
        page,
        (m) => PosicionDiariaDto.fromJson(m),
      );

  Future<Result<PageResult<ClienteContactoDto>>> listContactos({
    required String idClte,
    PageQuery page = const PageQuery(limit: 50),
  }) =>
      _list(
        '/cliente-contactos',
        idClte,
        page,
        (m) => ClienteContactoDto.fromJson(m),
      );

  /// Listado cartera (evita GET /clientes/{id} con guiones — RN-068).
  ///
  /// Con [idClte] la API filtra exacto (`GET /clientes?idClte=`).
  Future<Result<PageResult<ClienteResumenDto>>> listClientes({
    PageQuery page = const PageQuery(limit: 100),
    String? idClte,
    String? q,
  }) async {
    final result = await _client.get<List<ClienteResumenDto>>(
      '/clientes',
      query: {
        ...page.toQuery(),
        if (idClte != null && idClte.trim().isNotEmpty) 'idClte': idClte.trim(),
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
        if (_client.config.userId.trim().isNotEmpty)
          'correo': _client.config.userId.trim(),
        if (_client.config.carnetOficial.trim().isNotEmpty)
          'carnetOficial': _client.config.carnetOficial.trim(),
      },
      mapData: (raw) {
        if (raw is! List) return const <ClienteResumenDto>[];
        return [
          for (final e in raw)
            if (e is Map<String, dynamic>) ClienteResumenDto.fromJson(e),
        ];
      },
    );
    return result.when(
      ok: (s) => Ok(pageFromSuccess(s)),
      err: Err.new,
    );
  }

  /// Valida si el cliente existe (`GET /clientes?idClte=`).
  Future<Result<ClienteResumenDto?>> findByIdClte(String idClte) async {
    final id = idClte.trim();
    if (id.isEmpty) return const Ok(null);
    final page = await listClientes(
      page: const PageQuery(page: 1, limit: 5),
      idClte: id,
    );
    return page.when(
      ok: (p) {
        for (final c in p.items) {
          if ((c.idClte ?? '').toUpperCase() == id.toUpperCase()) {
            return Ok(c);
          }
        }
        return Ok(p.items.isEmpty ? null : p.items.first);
      },
      err: Err.new,
    );
  }

  Future<Result<PageResult<T>>> _list<T>(
    String path,
    String idClte,
    PageQuery page,
    T Function(Map<String, dynamic>) mapItem,
  ) async {
    final result = await _client.get<List<T>>(
      path,
      query: {
        ...page.toQuery(),
        'idClte': idClte,
        if (_client.config.userId.trim().isNotEmpty)
          'correo': _client.config.userId.trim(),
        if (_client.config.carnetOficial.trim().isNotEmpty)
          'carnetOficial': _client.config.carnetOficial.trim(),
      },
      mapData: (raw) {
        if (raw is! List) return <T>[];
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
