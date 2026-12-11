import '../core/api_exception.dart';
import '../core/page_query.dart';
import '../core/result.dart';
import '../models/dtos.dart';
import '../models/envelope.dart';
import '../models/totales_dto.dart';
import 'api_client.dart';

/// Consultas por oficial (APIs 1–7 + alta prospecto).
class OficialApi {
  OficialApi(this._client);

  final ApiClient _client;

  /// Carnet del oficial con sesión, listo para ir en la ruta (codificado: un
  /// `/`, `?` o `#` no puede alterar la URL). Vacío si no hay oficial.
  String get _carnet =>
      Uri.encodeComponent(_client.session.current.carnetOficial.trim());

  /// Sin oficial en sesión no se llama a la API: se responde un error
  /// controlado en vez de lanzar una excepción dentro del Future.
  BusinessFailure? _missingCarnet() =>
      _client.session.current.carnetOficial.trim().isEmpty
          ? const BusinessFailure(
              'No hay un oficial con sesión activa.',
              code: 401,
            )
          : null;

  Map<String, String> _baseQuery(PageQuery page,
          {Map<String, String>? extra}) =>
      {
        ...page.toQuery(),
        ...(_client.session.current.correoQuery),
        ...?extra,
      };

  Future<Result<PageResult<SeguimientoClienteDto>>> listSeguimiento({
    PageQuery page = const PageQuery(),
  }) async {
    final missing = _missingCarnet();
    if (missing != null) return Err(missing);
    final result = await _client.get<List<SeguimientoClienteDto>>(
      '/oficiales/$_carnet/seguimiento-clientes',
      query: _baseQuery(page),
      mapData: (raw) {
        if (raw is! List) return const <SeguimientoClienteDto>[];
        return [
          for (final e in raw)
            if (e is Map<String, dynamic>) SeguimientoClienteDto.fromJson(e),
        ];
      },
    );
    return result.when(
      ok: (s) => Ok(pageFromSuccess(s)),
      err: Err.new,
    );
  }

  /// Todas las gestiones del oficial (incluye MASIVA; no filtra TIPO_CARGA).
  Future<Result<PageResult<SeguimientoClienteDto>>> listGestiones({
    PageQuery page = const PageQuery(),
  }) async {
    final missing = _missingCarnet();
    if (missing != null) return Err(missing);
    final result = await _client.get<List<SeguimientoClienteDto>>(
      '/oficiales/$_carnet/gestiones',
      query: _baseQuery(page),
      mapData: (raw) {
        if (raw is! List) return const <SeguimientoClienteDto>[];
        return [
          for (final e in raw)
            if (e is Map<String, dynamic>) SeguimientoClienteDto.fromJson(e),
        ];
      },
    );
    return result.when(
      ok: (s) => Ok(pageFromSuccess(s)),
      err: Err.new,
    );
  }

  Future<Result<PageResult<SeguimientoClienteDto>>> listOportunidades({
    PageQuery page = const PageQuery(),
  }) async {
    final missing = _missingCarnet();
    if (missing != null) return Err(missing);
    final result = await _client.get<List<SeguimientoClienteDto>>(
      '/oficiales/$_carnet/oportunidades',
      query: _baseQuery(page),
      mapData: (raw) {
        if (raw is! List) return const <SeguimientoClienteDto>[];
        return [
          for (final e in raw)
            if (e is Map<String, dynamic>) SeguimientoClienteDto.fromJson(e),
        ];
      },
    );
    return result.when(
      ok: (s) => Ok(pageFromSuccess(s)),
      err: Err.new,
    );
  }

  Future<Result<RegistroProspectoResult>> registrarProspecto(
    RegistroProspectoRequest request,
  ) async {
    final missing = _missingCarnet();
    if (missing != null) return Err(missing);
    final result = await _client.post<RegistroProspectoResult>(
      '/oficiales/$_carnet/registro-cliente-accion-comercial',
      query: {
        ...(_client.session.current.correoQuery),
        'carnetOficial': _client.session.current.carnetOficial.trim(),
      },
      data: request.toJson(),
      mapData: (raw) => RegistroProspectoResult.fromJson(decodeJsonObject(raw)),
    );
    return result.when(
      ok: (s) => Ok(s.data),
      err: Err.new,
    );
  }

  /// periodo obligatorio: `YYYY-MM` (ej. 2026-11).
  Future<Result<TotalesOficialDto>> getTotales(
      {required String periodo}) async {
    final missing = _missingCarnet();
    if (missing != null) return Err(missing);
    final result = await _client.get<TotalesOficialDto>(
      '/oficiales/$_carnet/totales',
      query: {
        ...(_client.session.current.correoQuery),
        'periodo': periodo,
      },
      mapData: (raw) => TotalesOficialDto.fromJson(decodeJsonObject(raw)),
    );
    return result.when(
      ok: (s) => Ok(s.data),
      err: Err.new,
    );
  }

  Future<Result<List<PivoteAccionDto>>> getTotalesPorAccion({
    required String periodo,
  }) async {
    final missing = _missingCarnet();
    if (missing != null) return Err(missing);
    final result = await _client.get<List<PivoteAccionDto>>(
      '/oficiales/$_carnet/totales-por-accion',
      query: {
        ...(_client.session.current.correoQuery),
        'periodo': periodo,
      },
      mapData: (raw) {
        if (raw is! List) return const <PivoteAccionDto>[];
        return [
          for (final e in raw)
            if (e is Map<String, dynamic>) PivoteAccionDto.fromJson(e),
        ];
      },
    );
    return result.when(
      ok: (s) => Ok(s.data),
      err: Err.new,
    );
  }

  /// Embudo homogéneo (registros) por acción × status.
  ///
  /// Sin [periodo] la API local devuelve **toda** la data del oficial.
  Future<Result<List<PivoteAccionStatusDto>>> getTotalesAccionVsStatus({
    String? periodo,
  }) async {
    final missing = _missingCarnet();
    if (missing != null) return Err(missing);
    final result = await _client.get<List<PivoteAccionStatusDto>>(
      '/oficiales/$_carnet/totales-accion-vs-status',
      query: {
        ...(_client.session.current.correoQuery),
        if (periodo != null && periodo.trim().isNotEmpty)
          'periodo': periodo.trim(),
      },
      mapData: (raw) {
        if (raw is! List) return const <PivoteAccionStatusDto>[];
        return [
          for (final e in raw)
            if (e is Map<String, dynamic>) PivoteAccionStatusDto.fromJson(e),
        ];
      },
    );
    return result.when(
      ok: (s) => Ok(s.data),
      err: Err.new,
    );
  }
}
