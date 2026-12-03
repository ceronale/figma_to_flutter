import 'package:crm_api/crm_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fetchAllPages walks until hasNext is false', () async {
    final calls = <int>[];
    final result = await fetchAllPages<int>(
      pageSize: 2,
      fetchPage: (q) async {
        calls.add(q.page);
        final all = List.generate(5, (i) => i + 1); // 1..5
        final start = (q.page - 1) * q.limit;
        final slice = start >= all.length
            ? <int>[]
            : all.sublist(start, (start + q.limit).clamp(0, all.length));
        final totalPages = (all.length / q.limit).ceil();
        return Ok(
          PageResult(
            items: slice,
            page: q.page,
            limit: q.limit,
            totalRecords: all.length,
            totalPages: totalPages,
          ),
        );
      },
    );

    expect(result.isOk, isTrue);
    expect(result.valueOrNull, [1, 2, 3, 4, 5]);
    expect(calls, [1, 2, 3]);
  });

  test('fetchAllPages stops on empty page even if meta says more', () async {
    final result = await fetchAllPages<String>(
      pageSize: 10,
      fetchPage: (q) async => Ok(
        PageResult(
          items: q.page == 1 ? ['a'] : const [],
          page: q.page,
          limit: 10,
          totalRecords: 99,
          totalPages: 10,
        ),
      ),
    );

    expect(result.valueOrNull, ['a']);
  });

  test('fetchAllPages propagates Err', () async {
    final result = await fetchAllPages<int>(
      fetchPage: (q) async {
        if (q.page == 2) return const Err('boom');
        return const Ok(
          PageResult(
            items: [1, 2],
            page: 1,
            limit: 2,
            totalRecords: 4,
            totalPages: 2,
          ),
        );
      },
      pageSize: 2,
    );

    expect(result.isError, isTrue);
    expect(result.errorOrNull, 'boom');
  });
}
