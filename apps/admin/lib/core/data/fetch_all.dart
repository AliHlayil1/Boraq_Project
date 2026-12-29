import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase returns at most this many rows for one request.
const _pageSize = 1000;

/// Every row of [query], which must have a stable order. One request alone
/// would leave rows out without saying so.
Future<PostgrestList> fetchAll(
  PostgrestTransformBuilder<PostgrestList> Function() query,
) async {
  final rows = <PostgrestMap>[];
  while (true) {
    final page = await query().range(rows.length, rows.length + _pageSize - 1);
    rows.addAll(page);
    if (page.length < _pageSize) return rows;
  }
}
