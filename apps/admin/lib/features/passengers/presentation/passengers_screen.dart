import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_admin_shell.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_day_button.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_filter_tabs.dart';
import 'package:boraq_shared/core/widgets/boraq_list_card.dart';
import 'package:boraq_shared/core/widgets/boraq_page_header.dart';
import 'package:boraq_shared/core/widgets/boraq_select_menu.dart';
import 'package:boraq_shared/core/widgets/boraq_summary_grid.dart';
import 'package:boraq_shared/core/widgets/boraq_table.dart';
import 'package:boraq_shared/features/bookings/presentation/booking_labels.dart';

import '../domain/entities/trip_passenger.dart';
import 'passengers_providers.dart';

/// Who travels on a day's trips. Details are fixed once booked, so there is
/// nothing to edit here.
class PassengersScreen extends ConsumerWidget {
  const PassengersScreen({super.key});

  static const _horizon = Duration(days: 365);

  static String _boardingLabel(BoardingStatus status) => switch (status) {
    BoardingStatus.waiting => 'لم يصعد',
    BoardingStatus.boarded => 'صعد',
  };

  Future<void> _pickDay(
    BuildContext context,
    WidgetRef ref, {
    required DateTime shown,
    required DateTime today,
  }) async {
    final day = await showDatePicker(
      context: context,
      initialDate: shown,
      firstDate: today.subtract(_horizon),
      lastDate: today.add(_horizon),
    );
    if (day != null && context.mounted) {
      ref.read(passengersFilterProvider.notifier).showDay(day);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BoraqPage(
      child: BoraqAsyncView(
        value: ref.watch(passengersProvider),
        onRetry: () => ref.invalidate(passengersProvider),
        builder: (overview) => _content(context, ref, overview),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    PassengersOverview overview,
  ) {
    final filter = ref.watch(passengersFilterProvider);
    final filters = ref.read(passengersFilterProvider.notifier);
    final passengers = ref.watch(chosenTripPassengersProvider);
    final boarded = passengers.where((it) => it.passenger.isBoarded).length;
    final day = filter.day ?? overview.generatedAt;
    final trips = {for (final trip in overview.trips) trip.id: trip};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.lg,
      children: [
        BoraqPageHeader(
          title: 'قوائم المسافرين',
          subtitle: 'المسافرون على رحلات اليوم المختار ومقاعدهم وحالة صعودهم.',
          isDemo: overview.isDemo,
          actions: const [],
        ),
        BoraqSummaryGrid(
          cards: [
            BoraqSummaryCard(
              title: 'رحلات اليوم المختار',
              value: BoraqFormat.trips(trips.length),
              icon: Icons.route_outlined,
              iconBackground: BoraqColors.secondaryContainer,
              iconColor: BoraqColors.onSecondaryContainer,
            ),
            BoraqSummaryCard(
              title: 'المسافرون',
              value: BoraqFormat.passengers(passengers.length),
              icon: Icons.groups_outlined,
              iconBackground: BoraqColors.primaryContainer,
              iconColor: BoraqColors.primary,
            ),
            BoraqSummaryCard(
              title: 'صعدوا إلى الحافلة',
              value: BoraqFormat.passengers(boarded),
              icon: Icons.how_to_reg_outlined,
              iconBackground: BoraqColors.successContainer,
              iconColor: BoraqColors.onSuccessContainer,
            ),
            BoraqSummaryCard(
              title: 'لم يصعدوا بعد',
              value: BoraqFormat.passengers(passengers.length - boarded),
              icon: Icons.hourglass_top_outlined,
              iconBackground: BoraqColors.warningContainer,
              iconColor: BoraqColors.onWarningContainer,
            ),
          ],
        ),
        BoraqListCard(
          title: 'قائمة المسافرين',
          day: BoraqDayButton(
            key: const ValueKey('passengers-day'),
            day: day,
            onPressed: () =>
                _pickDay(context, ref, shown: day, today: overview.generatedAt),
          ),
          filters: [
            BoraqSelectMenu<String?>(
              options: [null, ...trips.keys],
              selected: filter.tripId,
              labelOf: (id) => switch (trips[id]) {
                null => 'كل الرحلات',
                final trip =>
                  '${trip.route} • ${BoraqFormat.time(trip.departureAt)}',
              },
              onChanged: filters.showTrip,
            ),
            BoraqFilterTabs(
              keyPrefix: 'boarding-filter',
              values: BoardingStatus.values,
              labelOf: _boardingLabel,
              selected: filter.boarding,
              onChanged: filters.showBoarding,
            ),
          ],
          empty: passengers.isEmpty
              ? const BoraqEmptyState(
                  icon: Icons.groups_outlined,
                  title: 'لا يوجد مسافرون',
                  message: 'لا حجوزات على الرحلات المختارة. اختر يوماً آخر.',
                )
              : const BoraqEmptyState(
                  icon: Icons.groups_outlined,
                  title: 'لا يوجد مسافرون مطابقون للتصفية الحالية',
                  message: 'غيّر حالة الصعود أو كلمات البحث لعرض النتائج.',
                ),
          minWidth: 880,
          columns: const [
            BoraqTableColumn('المقعد', flex: 9),
            BoraqTableColumn('المسافر', flex: 20),
            BoraqTableColumn('الرقم الوطني', flex: 16),
            BoraqTableColumn('الرحلة', flex: 20),
            BoraqTableColumn('الحجز', flex: 15),
            BoraqTableColumn('حالة الصعود', flex: 14),
          ],
          rows: [
            for (final entry in ref.watch(visiblePassengersProvider))
              _row(entry),
          ],
        ),
      ],
    );
  }

  BoraqTableRow _row(TripPassenger entry) {
    final passenger = entry.passenger;
    return BoraqTableRow(
      key: ValueKey(passenger.id),
      cells: [
        BoraqCell(
          passenger.seatNumber ?? '-',
          style: BoraqText.titleMd.on(BoraqColors.primary),
        ),
        BoraqCell(passenger.name, detail: BoraqFormat.ltr(passenger.phone)),
        BoraqCell(
          BoraqFormat.ltr(passenger.nationalId),
          style: BoraqText.bodyMd.on(BoraqColors.onSurface),
        ),
        BoraqCell(
          entry.trip.route,
          detail: BoraqFormat.dateAndTime(entry.trip.departureAt),
        ),
        BoraqCell(
          BoraqFormat.ltr(entry.bookingReference),
          detail: bookingStatusLabel(entry.bookingStatus),
          style: BoraqText.monoMd.on(BoraqColors.primary),
        ),
        BoraqBadge(
          label: _boardingLabel(entry.boarding),
          tone: switch (entry.boarding) {
            BoardingStatus.boarded => BoraqTone.success,
            BoardingStatus.waiting => BoraqTone.warning,
          },
          showDot: true,
          verticalPadding: 4,
        ),
      ],
    );
  }
}
