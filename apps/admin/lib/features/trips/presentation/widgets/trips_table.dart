import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_day_button.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_filter_tabs.dart';
import 'package:boraq_shared/core/widgets/boraq_route_label.dart';
import 'package:boraq_shared/core/widgets/boraq_row_action.dart';
import 'package:boraq_shared/core/widgets/boraq_select_menu.dart';
import 'package:boraq_shared/core/widgets/boraq_table.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';
import 'package:boraq_shared/features/trips/presentation/widgets/trip_status_badge.dart';

/// The trips of every day or of one, with city and status filters.
class TripsTable extends StatelessWidget {
  const TripsTable({
    super.key,
    required this.trips,
    required this.day,
    required this.onPickDay,
    required this.onShowAllDays,
    required this.cities,
    required this.city,
    required this.onCityChanged,
    required this.status,
    required this.onStatusChanged,
    required this.onShowDetails,
    required this.onEdit,
  });

  static const _columns = [
    BoraqTableColumn('رقم الرحلة', flex: 99),
    BoraqTableColumn('المسار', flex: 143),
    BoraqTableColumn('الانطلاق / الوصول', flex: 123),
    BoraqTableColumn('الحافلة والسائق', flex: 116),
    BoraqTableColumn('الإشغال', flex: 135),
    BoraqTableColumn('التسعيرة', flex: 120),
    BoraqTableColumn('الحالة', flex: 128),
    BoraqTableColumn('إجراءات', flex: 86),
  ];

  final List<Trip> trips;

  /// Null when every day is shown.
  final DateTime? day;
  final VoidCallback onPickDay;
  final VoidCallback onShowAllDays;
  final List<String> cities;
  final String? city;
  final ValueChanged<String?> onCityChanged;
  final TripStatus? status;
  final ValueChanged<TripStatus?> onStatusChanged;
  final ValueChanged<Trip> onShowDetails;

  /// Null for staff who may only look.
  final ValueChanged<Trip>? onEdit;

  @override
  Widget build(BuildContext context) {
    return BoraqCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(11)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: BoraqSpacing.md,
                runSpacing: 12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const BoraqSectionTitle(title: 'جدول الرحلات'),
                      BoraqDayButton(
                        key: const ValueKey('trips-day'),
                        day: day,
                        onPressed: onPickDay,
                      ),
                      if (day != null)
                        TextButton(
                          key: const ValueKey('trips-all-days'),
                          onPressed: onShowAllDays,
                          child: const Text('عرض كل الأيام'),
                        ),
                    ],
                  ),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: BoraqSpacing.sm,
                    runSpacing: BoraqSpacing.sm,
                    children: [
                      BoraqSelectMenu<String?>(
                        options: [null, ...cities],
                        selected: city,
                        labelOf: (city) => city ?? 'كل المحافظات',
                        onChanged: onCityChanged,
                      ),
                      BoraqFilterTabs(
                        keyPrefix: 'trip-filter',
                        values: TripStatus.values,
                        labelOf: tripStatusLabel,
                        selected: status,
                        onChanged: onStatusChanged,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(),
            if (trips.isEmpty)
              const BoraqEmptyState(
                icon: Icons.route_outlined,
                title: 'لا توجد رحلات مطابقة للتصفية الحالية',
                message: 'اختر يوماً أو محافظة أخرى أو غيّر حالة الرحلة لعرض النتائج.',
              )
            else
              BoraqTable(
                minWidth: 960,
                columns: _columns,
                rows: [for (final trip in trips) _row(trip)],
              ),
          ],
        ),
      ),
    );
  }

  BoraqTableRow _row(Trip trip) {
    return BoraqTableRow(
      key: ValueKey(trip.reference),
      cells: [
        Text(
          trip.reference,
          textDirection: TextDirection.ltr,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: BoraqText.monoMd.on(BoraqColors.primary),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            BoraqRouteLabel(
              origin: trip.origin,
              destination: trip.destination,
              textStyle: BoraqText.labelLg,
              spacing: 6,
            ),
            _Line(
              trip.bus.name,
              BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
            ),
          ],
        ),
        _Times(departureAt: trip.departureAt, arrivalAt: trip.arrivalAt),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Line(
              'حافلة ${trip.bus.plate}',
              BoraqText.labelMd.on(BoraqColors.onSurface),
            ),
            _Line(
              trip.driver.name,
              BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
            ),
          ],
        ),
        _Occupancy(trip: trip),
        _Line(
          BoraqFormat.syp(trip.priceSyp),
          BoraqText.labelLg.on(BoraqColors.onSurface),
        ),
        TripStatusBadge(status: trip.status),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BoraqRowAction(
              key: ValueKey('details-${trip.reference}'),
              icon: Icons.visibility_outlined,
              tooltip: 'تفاصيل الرحلة ${BoraqFormat.ltr(trip.reference)}',
              onPressed: () => onShowDetails(trip),
            ),
            if (onEdit case final onEdit?)
              BoraqRowAction(
                key: ValueKey('edit-${trip.reference}'),
                icon: Icons.edit_outlined,
                tooltip: trip.isEditable
                    ? 'تعديل الرحلة ${BoraqFormat.ltr(trip.reference)}'
                    : 'لا يمكن تعديل رحلة ${tripStatusLabel(trip.status)}',
                onPressed: trip.isEditable ? () => onEdit(trip) : null,
              ),
          ],
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.text, this.style);

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}

/// The departure date above both times.
class _Times extends StatelessWidget {
  const _Times({required this.departureAt, required this.arrivalAt});

  final DateTime departureAt;
  final DateTime arrivalAt;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Line(
          BoraqFormat.date(departureAt),
          BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
        ),
        Text.rich(
          TextSpan(
            text: BoraqFormat.time(departureAt),
            children: [
              TextSpan(
                text: '  —  ${BoraqFormat.time(arrivalAt)}',
                style: BoraqText.labelMd.on(BoraqColors.onSurfaceVariant),
              ),
            ],
          ),
          maxLines: 1,
          style: BoraqText.labelMd.on(BoraqColors.onSurface),
        ),
      ],
    );
  }
}

class _Occupancy extends StatelessWidget {
  const _Occupancy({required this.trip});

  static const _nearlyFull = .8;

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: BoraqSpacing.sm,
      children: [
        Text(
          '${trip.bookedSeats}/${trip.bus.seatCount}',
          textDirection: TextDirection.ltr,
          style: BoraqText.labelMd.on(BoraqColors.onSurface),
        ),
        SizedBox(
          width: 64,
          child: LinearProgressIndicator(
            value: trip.occupancy,
            minHeight: 6,
            borderRadius: BoraqRadius.pill,
            backgroundColor: BoraqColors.surfaceContainer,
            color: trip.occupancy >= _nearlyFull
                ? BoraqColors.accent
                : BoraqColors.secondary,
          ),
        ),
      ],
    );
  }
}
