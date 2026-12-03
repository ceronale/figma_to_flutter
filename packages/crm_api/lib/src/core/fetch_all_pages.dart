import 'page_query.dart';
import 'result.dart';

/// Max page size allowed by sistematica.
const int kApiMaxPageLimit = 100;

/// Safety cap: 100 × 50 = 5 000 rows. Prevents infinite loops if meta lies.
const int kFetchAllMaxPages = 50;

/// Walks `page=1…N` until [PageResult.hasNext] is false (or empty page).
///
/// Use when the UI still filters/searches in memory (Activos/Logrados/Agenda)
/// but the API paginates at `limit ≤ 100`. Prefer this over a single
/// `limit: 100` call so >100 rows are not silently truncated.
Future<Result<List<T>>> fetchAllPages<T>({
  required Future<Result<PageResult<T>>> Function(PageQuery query) fetchPage,
  int pageSize = kApiMaxPageLimit,
  int maxPages = kFetchAllMaxPages,
}) async {
  final limit = pageSize.clamp(1, kApiMaxPageLimit);
  final all = <T>[];

  for (var page = 1; page <= maxPages; page++) {
    final result = await fetchPage(PageQuery(page: page, limit: limit));
    if (result.isError) return Err(result.errorOrNull!);

    final chunk = result.valueOrNull!;
    all.addAll(chunk.items);

    final exhausted = !chunk.hasNext ||
        chunk.items.isEmpty ||
        chunk.items.length < limit;
    if (exhausted) {
      return Ok(all);
    }
  }

  return Ok(all);
}
