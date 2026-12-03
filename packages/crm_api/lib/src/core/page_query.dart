/// Paginación sistematica (base 1, limit 1–100).
class PageQuery {
  const PageQuery({
    this.page = 1,
    this.limit = 20,
    this.sort,
  });

  final int page;
  final int limit;
  final String? sort;

  Map<String, String> toQuery() => {
        'page': '$page',
        'limit': '$limit',
        if (sort != null && sort!.isNotEmpty) 'sort': sort!,
      };

  PageQuery copyWith({int? page, int? limit, String? sort}) => PageQuery(
        page: page ?? this.page,
        limit: limit ?? this.limit,
        sort: sort ?? this.sort,
      );
}

class PageResult<T> {
  const PageResult({
    required this.items,
    required this.page,
    required this.limit,
    required this.totalRecords,
    required this.totalPages,
  });

  final List<T> items;
  final int page;
  final int limit;
  final int totalRecords;
  final int totalPages;

  bool get hasNext => page < totalPages;
  bool get hasPrevious => page > 1;
}
