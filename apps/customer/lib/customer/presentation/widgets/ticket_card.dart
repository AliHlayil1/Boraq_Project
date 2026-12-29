import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_logo_mark.dart';
import 'package:boraq_shared/core/widgets/boraq_qr_code.dart';

import '../../domain/customer_trip.dart';
import 'trip_card.dart';

/// The boarding ticket of a confirmed booking: one QR code for everyone in it.
class TicketCard extends StatelessWidget {
  const TicketCard({super.key, required this.booking});

  final CustomerBooking booking;

  @override
  Widget build(BuildContext context) {
    final trip = booking.trip;
    final record = booking.booking;
    return BoraqCard(
      key: ValueKey('ticket-card-${booking.id}'),
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(11)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: BoraqColors.primary,
              child: Padding(
                padding: const EdgeInsets.all(BoraqSpacing.md),
                child: Row(
                  spacing: 12,
                  children: [
                    const BoraqLogoMark(),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'تذكرة صعود إلكترونية',
                            style: BoraqText.titleMd.on(BoraqColors.onPrimary),
                          ),
                          Text(
                            BoraqFormat.ltr(record.reference),
                            style: BoraqText.monoMd.on(
                              BoraqColors.accentContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const BoraqBadge(label: 'صالحة', tone: BoraqTone.success),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(BoraqSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  TripTimes(trip: trip),
                  const Divider(),
                  FactLine(
                    label: 'تاريخ السفر',
                    value: BoraqFormat.longDate(trip.trip.departureAt),
                  ),
                  FactLine(label: 'الشركة', value: trip.companyName),
                  FactLine(label: 'الحافلة', value: trip.busLabel),
                  const Divider(),
                  for (final passenger in record.passengers)
                    Row(
                      spacing: BoraqSpacing.sm,
                      children: [
                        Expanded(
                          child: Text(
                            passenger.name,
                            style: BoraqText.labelLg.on(BoraqColors.onSurface),
                          ),
                        ),
                        if (passenger.isBoarded)
                          const BoraqBadge(
                            label: 'صعد',
                            tone: BoraqTone.success,
                          ),
                        BoraqBadge(
                          label: 'مقعد ${passenger.seatNumber ?? '-'}',
                          tone: BoraqTone.info,
                        ),
                      ],
                    ),
                  const Divider(),
                  Center(
                    child: BoraqQrCode(
                      data: record.ticketToken,
                      semanticLabel: 'رمز التذكرة للحجز ${record.reference}',
                      size: 200,
                    ),
                  ),
                  Text(
                    'أبرز هذا الرمز لمساعد السائق عند الصعود إلى الحافلة',
                    textAlign: TextAlign.center,
                    style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
