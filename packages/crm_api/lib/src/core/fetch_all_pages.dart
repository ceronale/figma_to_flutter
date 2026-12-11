import 'page_query.dart';
import 'result.dart';

/// Max page size allowed by sistematica.
const int kApiMaxPageLimit = 100;

/// Safety cap: 100 × 50 = 5 000 rows. Prevents infinite loops if meta lies.
const int kFetchAllMaxPages = 50;

/// Walks `page=1…N` until [PageResult.hasNext] is false (or empty page).
///
/// Use when the UI still filters/searches in memory (Activos/Logrados/Agenda)
/// but the API paginates at `limit ≤ 100`. Prefer this over a single
/// `limit: 100` call so >100 rows are not silently truncated.
///
/// Robustez:
/// - El corte lo decide `meta` (`hasNext`), NO el largo de la página ya
///   mapeada: un mapper que descarta filas inválidas no debe cortar la
///   lectura de las páginas siguientes (p. ej. el directorio de oficiales).
/// - Si la API responde otra página de la pedida (ignora `page`), se corta
///   sin sumar filas repetidas.
/// - [keyOf] (opcional) descarta filas ya vistas.
/// - Al llegar al tope [maxPages] con más páginas pendientes se llama
///   [onTruncated] (la lista devuelta queda incompleta).
Future<Result<List<T>>> fetchAllPages<T>({
  required Future<Result<PageResult<T>>> Function(PageQuery query) fetchPage,
  int pageSize = kApiMaxPageLimit,
  int maxPages = kFetchAllMaxPages,
  Object? Function(T item)? keyOf,
  void Function()? onTruncated,
}) async {
  final limit = pageSize.clamp(1, kApiMaxPageLimit);
  final all = <T>[];
  final seen = <Object?>{};

  for (var page = 1; page <= maxPages; page++) {
    final result = await fetchPage(PageQuery(page: page, limit: limit));
    if (result.isError) return Err(result.errorOrNull!);

    final chunk = result.valueOrNull!;
    // La API no respetó `page`: lo que llega ya se leyó.
    if (page > 1 && chunk.page != page) return Ok(all);

    var added = 0;
    for (final item in chunk.items) {
      if (keyOf != null && !seen.add(keyOf(item))) continue;
      all.add(item);
      added++;
    }

    if (!chunk.hasNext || chunk.items.isEmpty) return Ok(all);
    // Todo repetido: la API devuelve siempre lo mismo.
    if (keyOf != null && added == 0) return Ok(all);

    if (page == maxPages) onTruncated?.call();
  }

  return Ok(all);
}
