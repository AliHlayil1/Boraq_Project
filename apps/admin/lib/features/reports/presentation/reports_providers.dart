import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/navigation/search_query.dart';
import 'package:boraq_shared/core/time/boraq_period.dart';

import '../data/reports_repository_provider.dart';
import '../domain/entities/company_report.dart';

final reportProvider = FutureProvider.autoDispose<CompanyReport>(
  (ref) => ref
      .watch(reportsRepositoryProvider)
      .loadReport(ref.watch(periodProvider(AdminDestination.reports))),
);

/// The trips left by the search. The totals always cover the whole period.
final visibleTripReportsProvider = Provider.autoDispose<List<TripReport>>((
  ref,
) {
  final query = ref.watch(searchQueryProvider(AdminDestination.reports));
  return [
    for (final trip
        in ref.watch(reportProvider).value?.trips ?? const <TripReport>[])
      if (trip.matches(query)) trip,
  ];
});
