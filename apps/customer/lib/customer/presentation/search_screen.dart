import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';

import '../domain/customer_trip.dart';
import 'customer_providers.dart';
import 'customer_router.dart';
import 'widgets/search_form.dart';
import 'widgets/trip_card.dart';

/// The trips that match a search.
class SearchScreen extends ConsumerWidget {
  const SearchScreen({super.key, required this.search});

  final TripSearch search;

  static String _title(TripSearch search) =>
      switch ((search.origin, search.destination)) {
        (null, null) => 'كل الرحلات',
        (final origin?, null) => 'الرحلات من $origin',
        (null, final destination?) => 'الرحلات إلى $destination',
        (final origin?, final destination?) => 'من $origin إلى $destination',
      };

  Future<void> _edit(BuildContext context) async {
    final changed = await showModalBottomSheet<TripSearch>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SearchForm(
            initial: search,
            showsCompany: true,
            onSearch: (search) => Navigator.pop(context, search),
          ),
        ),
      ),
    );
    if (changed != null && context.mounted) {
      context.pushReplacement(CustomerPaths.search(changed));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = tripSearchProvider(search);
    final day = search.day;
    final company = search.companyId == null
        ? null
        : ref
              .watch(companiesProvider)
              .value
              ?.where((company) => company.id == search.companyId)
              .firstOrNull
              ?.name;
    return BoraqMobilePage(
      title: _title(search),
      subtitle: [
        day == null ? 'كل الأيام' : BoraqFormat.longDate(day),
        ?company,
      ].join(' • '),
      onRefresh: () =>
          ref.refresh(provider.future).then((_) {}, onError: (_) {}),
      children: [
        OutlinedButton.icon(
          key: const ValueKey('edit-search'),
          onPressed: () => _edit(context),
          icon: const Icon(Icons.tune, size: 18),
          label: const Text('تعديل البحث'),
        ),
        BoraqAsyncView(
          value: ref.watch(provider),
          onRetry: () => ref.invalidate(provider),
          builder: (trips) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              if (trips.isEmpty) ...[
                const BoraqCard(
                  padding: EdgeInsets.zero,
                  child: BoraqEmptyState(
                    icon: Icons.search_off,
                    title: 'لا توجد رحلات متاحة',
                    message: 'لم نجد رحلات مطابقة لبحثك. جرّب يوماً آخر أو وسّع البحث.',
                  ),
                ),
                if (day != null)
                  FilledButton(
                    key: const ValueKey('search-any-day'),
                    onPressed: () => context.pushReplacement(
                      CustomerPaths.search((
                        origin: search.origin,
                        destination: search.destination,
                        day: null,
                        companyId: search.companyId,
                      )),
                    ),
                    child: const Text('عرض كل الأيام'),
                  ),
              ] else
                Text(
                  'النتائج: ${BoraqFormat.trips(trips.length)}',
                  style: BoraqText.labelMd.on(BoraqColors.onSurfaceVariant),
                ),
              for (final trip in trips)
                TripCard(trip: trip, showsDate: day == null),
            ],
          ),
        ),
      ],
    );
  }
}
