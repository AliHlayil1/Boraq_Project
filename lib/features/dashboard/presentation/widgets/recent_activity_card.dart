import 'package:material_ui/material_ui.dart';

import '../../../../core/formatting/boraq_formatters.dart';
import '../../../../core/theme/boraq_theme.dart';
import '../../../../core/widgets/boraq_card.dart';
import '../../domain/entities/dashboard_snapshot.dart';

/// Timeline of the company's latest events.
class RecentActivityCard extends StatelessWidget {
  const RecentActivityCard({super.key, required this.activities});

  final List<DashboardActivity> activities;

  @override
  Widget build(BuildContext context) {
    return BoraqCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BoraqSectionTitle(title: 'آخر النشاطات'),
          const SizedBox(height: 12),
          if (activities.isEmpty)
            Text(
              'لا توجد نشاطات حديثة',
              style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
            ),
          for (final (index, activity) in activities.indexed)
            _TimelineEntry(
              activity: activity,
              isLast: index == activities.length - 1,
            ),
        ],
      ),
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({required this.activity, required this.isLast});

  static const _dotSize = 12.0;
  static const _dotTop = 6.0;

  final DashboardActivity activity;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final color = switch (activity.kind) {
      ActivityKind.bookingReceived => BoraqColors.secondary,
      ActivityKind.bookingConfirmed => BoraqColors.success,
      ActivityKind.tripAdded => BoraqColors.accent,
      ActivityKind.payment => BoraqColors.primary,
      ActivityKind.bus => BoraqColors.warning,
    };
    return Stack(
      children: [
        if (!isLast)
          const PositionedDirectional(
            start: (_dotSize - 2) / 2,
            top: _dotTop + _dotSize + 4,
            bottom: 0,
            width: 2,
            child: ColoredBox(color: BoraqColors.outlineVariant),
          ),
        PositionedDirectional(
          start: 0,
          top: _dotTop,
          child: DecoratedBox(
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: const SizedBox.square(dimension: _dotSize),
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: 26,
            top: 2,
            bottom: isLast ? 0 : 14,
          ),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  activity.title,
                  style: BoraqText.labelMd.on(BoraqColors.onSurface),
                ),
                Text(
                  BoraqFormat.isolateReferences(activity.detail),
                  style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
                ),
                Text(
                  BoraqFormat.time(activity.occurredAt),
                  style: BoraqText.labelMd.on(BoraqColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
