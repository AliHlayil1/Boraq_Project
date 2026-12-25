import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'admin_destination.dart';

/// What is typed in the top bar's search, kept while the screen is open.
final searchQueryProvider = NotifierProvider.autoDispose
    .family<SearchQuery, String, AdminDestination>(SearchQuery.new);

class SearchQuery extends Notifier<String> {
  SearchQuery(this.destination);

  final AdminDestination destination;

  @override
  String build() => '';

  void change(String query) => state = query;
}
