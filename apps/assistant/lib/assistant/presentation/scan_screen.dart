import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';
import 'package:boraq_shared/core/widgets/boraq_notice.dart';

import '../data/assistant_repository_provider.dart';
import '../domain/assigned_trip.dart';
import '../domain/assistant_repository.dart';
import 'assistant_providers.dart';
import 'widgets/passenger_tile.dart';
import 'widgets/ticket_scanner.dart';

/// Scans tickets for one trip and boards their passengers one by one.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key, required this.tripId});

  final String tripId;

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  /// The ticket being checked or shown; null while the camera looks for one.
  String? _code;
  List<TripPassenger>? _passengers;
  String? _failure;

  /// Whether checking the same ticket again may help.
  var _canRetry = false;

  /// Passengers whose boarding is being saved.
  final _saving = <String>{};

  void _scanAnother() => setState(() {
    _code = null;
    _passengers = null;
    _failure = null;
  });

  Future<void> _check(String code) async {
    // The camera keeps reporting the ticket it sees.
    if (_code != null && _failure == null) return;
    setState(() {
      _code = code;
      _failure = null;
    });
    List<TripPassenger>? passengers;
    String? failure;
    var canRetry = false;
    try {
      final booking = await ref
          .read(assistantRepositoryProvider)
          .scanTicket(code);
      if (!mounted) return;
      if (booking.tripId == widget.tripId) {
        passengers = booking.passengers;
      } else {
        failure = _otherTrip(booking.tripId);
      }
    } on AssistantRefusedException {
      failure =
          'التذكرة غير صالحة. قد يكون الحجز غير مؤكد أو ملغى، أو الرحلة '
          'منتهية أو غير مسندة إليك.';
    } catch (error, stackTrace) {
      debugPrint('Checking a ticket failed: $error\n$stackTrace');
      failure = 'تعذّر التحقق من التذكرة، تحقق من الإنترنت وحاول مجدداً.';
      canRetry = true;
    }
    if (!mounted) return;
    setState(() {
      _passengers = passengers;
      _failure = failure;
      _canRetry = canRetry;
    });
  }

  String _otherTrip(String tripId) {
    final trip = ref.read(assignedTripsProvider).value?.byId(tripId);
    return trip == null
        ? 'هذه التذكرة لرحلة أخرى.'
        : 'هذه التذكرة لرحلة أخرى: ${BoraqFormat.ltr(trip.reference)} من '
              '${trip.origin} إلى ${trip.destination}، '
              '${BoraqFormat.dateAndTime(trip.departureAt)}.';
  }

  Future<void> _board(TripPassenger passenger) async {
    setState(() => _saving.add(passenger.id));
    String? problem;
    var isBoarded = true;
    try {
      await ref.read(assistantRepositoryProvider).boardPassenger(passenger.id);
    } on AssistantRefusedException catch (error) {
      isBoarded = error.refusal == AssistantRefusal.alreadyBoarded;
      problem = isBoarded
          ? 'سبق تأكيد صعود ${passenger.name}'
          : 'لم تعد هذه التذكرة صالحة';
    } catch (error, stackTrace) {
      debugPrint('Boarding failed: $error\n$stackTrace');
      isBoarded = false;
      problem = 'تعذّر تأكيد الصعود، تحقق من الإنترنت وحاول مجدداً';
    }
    if (!mounted) return;
    ref.invalidate(tripPassengersProvider(widget.tripId));
    setState(() {
      _saving.remove(passenger.id);
      if (!isBoarded) return;
      _passengers = [
        for (final other in _passengers ?? const <TripPassenger>[])
          other.id == passenger.id ? other.boarded() : other,
      ];
    });
    if (problem != null) showBoraqNotice(context, problem);
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the trips loaded, to name the trip of a wrong ticket.
    final trip = ref.watch(assignedTripsProvider).value?.byId(widget.tripId);
    final subtitle = trip == null
        ? null
        : '${BoraqFormat.ltr(trip.reference)} • '
              '${trip.origin} ← ${trip.destination}';
    if (_code == null) return _camera(context, subtitle);

    final passengers = _passengers;
    final failure = _failure;
    return BoraqMobilePage(
      title: passengers == null ? 'مسح تذكرة' : 'ركاب الحجز',
      subtitle: subtitle,
      bottom: passengers == null && failure == null
          ? null
          : FilledButton.icon(
              key: const ValueKey('scan-another'),
              onPressed: _saving.isEmpty ? _scanAnother : null,
              icon: const Icon(Icons.qr_code_scanner, size: 20),
              label: const Text('مسح تذكرة أخرى'),
            ),
      children: [
        if (failure != null)
          _Result(
            icon: Icons.cancel_outlined,
            color: BoraqColors.error,
            background: BoraqColors.errorContainer,
            text: failure,
            action: _canRetry
                ? OutlinedButton(
                    key: const ValueKey('retry-ticket'),
                    onPressed: () => _check(_code!),
                    child: const Text('إعادة المحاولة'),
                  )
                : null,
          )
        else if (passengers == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 120),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          if (passengers.every((passenger) => passenger.isBoarded))
            const _Result(
              icon: Icons.check_circle_outline,
              color: BoraqColors.success,
              background: BoraqColors.successContainer,
              text: 'صعد كل ركاب هذا الحجز.',
            )
          else
            const BoraqCard(
              padding: EdgeInsets.all(BoraqSpacing.md),
              child: BoraqSectionTitle(
                title: 'التذكرة صالحة',
                subtitle:
                    'أكّد صعود كل راكب على حدة. لا يمكن التراجع بعد التأكيد.',
              ),
            ),
          for (final passenger in passengers)
            PassengerTile(
              key: ValueKey('passenger-${passenger.id}'),
              passenger: passenger,
              action: FilledButton(
                key: ValueKey('board-${passenger.id}'),
                onPressed: _saving.contains(passenger.id)
                    ? null
                    : () => _board(passenger),
                child: const Text('تأكيد الصعود'),
              ),
            ),
        ],
      ],
    );
  }

  Widget _camera(BuildContext context, String? subtitle) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('مسح تذكرة'),
            if (subtitle != null)
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
              ),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: ref.watch(ticketScannerProvider)(_check)),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.all(BoraqSpacing.md),
            child: Text(
              'وجّه الكاميرا نحو رمز التذكرة. رمز واحد لكل ركاب الحجز.',
              textAlign: TextAlign.center,
              style: BoraqText.bodyMd.on(BoraqColors.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({
    required this.icon,
    required this.color,
    required this.background,
    required this.text,
    this.action,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(BoraqSpacing.md),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BoraqRadius.card,
        ),
        child: Column(
          spacing: 12,
          children: [
            Icon(icon, size: 40, color: color),
            Text(
              text,
              textAlign: TextAlign.center,
              style: BoraqText.titleMd.on(BoraqColors.onSurface),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}
