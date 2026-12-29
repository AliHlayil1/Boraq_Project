import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_page_header.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';
import 'package:boraq_shared/features/trips/domain/entities/trips_overview.dart';

import 'trip_form.dart';
import 'trips_providers.dart';
import 'widgets/trip_details_dialog.dart';
import 'widgets/trip_form_dialog.dart';
import 'widgets/trips_summary_grid.dart';
import 'widgets/trips_table.dart';

class TripsScreen extends ConsumerWidget {
  const TripsScreen({super.key});

  Future<void> _showForm(
    BuildContext context,
    WidgetRef ref,
    TripsOverview overview, {
    Trip? trip,
  }) async {
    final trips = ref.read(tripsProvider.notifier);
    final result = await showDialog<TripFormResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => TripFormDialog(
        overview: overview,
        day: ref.read(tripsFilterProvider).day ?? overview.generatedAt,
        trip: trip,
        onSubmit: (draft) =>
            trip == null ? trips.schedule(draft) : trips.change(trip, draft),
        onCancelTrip: trip == null ? null : () => trips.cancel(trip),
      ),
    );
    if (result == null || !context.mounted) return;
    final reference = trip == null ? '' : BoraqFormat.ltr(trip.reference);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(switch (result) {
            TripFormResult.cancelled => 'تم إلغاء الرحلة $reference',
            _ when trip == null => 'تمت جدولة الرحلة',
            _ => 'تم حفظ تعديلات الرحلة $reference',
          }),
        ),
      );
  }

  Future<void> _showDetails(
    BuildContext context,
    WidgetRef ref,
    TripsOverview overview,
    Trip trip,
  ) {
    final trips = ref.read(tripsProvider.notifier);
    final canManage = ref.read(sessionProvider)?.canManageTrips ?? false;
    return showDialog<void>(
      context: context,
      builder: (_) => TripDetailsDialog(
        trip: trip,
        today: overview.generatedAt,
        onAddExpense: canManage
            ? (expense) => trips.addExpense(trip, expense)
            : null,
      ),
    );
  }

  Future<void> _pickDay(
    BuildContext context,
    WidgetRef ref, {
    required DateTime shown,
    required DateTime today,
  }) async {
    final day = await showDatePicker(
      context: context,
      initialDate: shown,
      firstDate: today.subtract(tripPlanningHorizon),
      lastDate: today.add(tripPlanningHorizon),
    );
    if (day != null && context.mounted) {
      ref.read(tripsFilterProvider.notifier).showDay(day);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BoraqPage(
      child: BoraqAsyncView(
        value: ref.watch(tripsProvider),
        onRetry: () => ref.invalidate(tripsProvider),
        builder: (overview) => _content(context, ref, overview),
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, TripsOverview overview) {
    final canManage = ref.watch(sessionProvider)?.canManageTrips ?? false;
    final filter = ref.watch(tripsFilterProvider);
    final filters = ref.read(tripsFilterProvider.notifier);
    final today = overview.generatedAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        BoraqPageHeader(
          title: 'إدارة الرحلات وجدولة المسارات الداخلية',
          subtitle:
              'تنظيم مواعيد الانطلاق بين المحافظات، تخصيص الحافلات والسائقين، '
              'ومتابعة الإشغال الفوري.',
          isDemo: overview.isDemo,
          actions: [
            if (canManage)
              FilledButton.icon(
                onPressed: () => _showForm(context, ref, overview),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('جدولة رحلة جديدة'),
                style: const ButtonStyle(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
          ],
        ),
        TripsSummaryGrid(summary: overview.summary),
        TripsTable(
          trips: ref.watch(visibleTripsProvider),
          day: filter.day,
          onPickDay: () =>
              _pickDay(context, ref, shown: filter.day ?? today, today: today),
          onShowAllDays: () => filters.showDay(null),
          cities: overview.cities,
          city: filter.city,
          onCityChanged: filters.showCity,
          status: filter.status,
          onStatusChanged: filters.showStatus,
          onShowDetails: (trip) => _showDetails(context, ref, overview, trip),
          onEdit: canManage
              ? (trip) => _showForm(context, ref, overview, trip: trip)
              : null,
        ),
      ],
    );
  }
}
