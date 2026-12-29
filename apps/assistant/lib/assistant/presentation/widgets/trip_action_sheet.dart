import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';

import '../../domain/assigned_trip.dart';
import '../../domain/assistant_repository.dart';
import '../assistant_providers.dart';
import 'passengers_card.dart';

/// Asks before starting or ending a trip, because neither can be undone.
/// Closes with true once it is saved.
class TripActionSheet extends ConsumerStatefulWidget {
  const TripActionSheet({super.key, required this.trip, required this.isStart});

  final AssignedTrip trip;
  final bool isStart;

  @override
  ConsumerState<TripActionSheet> createState() => _TripActionSheetState();
}

class _TripActionSheetState extends ConsumerState<TripActionSheet>
    with FormSubmission<TripActionSheet> {
  @override
  String describeFailure(Object error) => switch (error) {
    AssistantRefusedException(refusal: AssistantRefusal.tripChanged) =>
      'تغيّرت حالة هذه الرحلة، أغلق النافذة وحدّث الصفحة',
    AssistantRefusedException(refusal: AssistantRefusal.notAllowed) =>
      'هذه الرحلة لم تعد مسندة إليك',
    _ => 'تعذّر حفظ حالة الرحلة، تحقق من الإنترنت وحاول مجدداً',
  };

  Future<void> _submit() async {
    final trips = ref.read(assignedTripsProvider.notifier);
    final isSaved = await submit(
      () => widget.isStart
          ? trips.start(widget.trip.id)
          : trips.end(widget.trip.id),
    );
    if (isSaved && mounted) Navigator.pop(context, true);
  }

  /// Warns only: a passenger may simply not have come.
  String? get _warning {
    final passengers = ref.watch(tripPassengersProvider(widget.trip.id)).value;
    if (passengers == null) {
      return 'لم تُحمّل قائمة الركاب، راجعها قبل المتابعة.';
    }
    final missing = passengers.length - boardedCount(passengers);
    return missing == 0
        ? null
        : 'لم يصعد $missing من ${passengers.length} ركاب.';
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final isStart = widget.isStart;
    final warning = _warning;
    return PopScope(
      canPop: !isBusy,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(BoraqSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: BoraqSpacing.md,
            children: [
              Text(
                isStart ? 'تأكيد بدء الرحلة؟' : 'تأكيد إنهاء الرحلة؟',
                style: BoraqText.titleLg.on(BoraqColors.onSurface),
              ),
              Text(
                'الرحلة ${BoraqFormat.ltr(trip.reference)} من ${trip.origin} إلى '
                '${trip.destination}، موعد '
                '${isStart ? 'انطلاقها' : 'وصولها'} '
                '${BoraqFormat.dateAndTime(isStart ? trip.departureAt : trip.arrivalAt)}. '
                'لا يمكن التراجع بعد التأكيد.',
                style: BoraqText.bodyMd.on(BoraqColors.onSurface),
              ),
              if (warning != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: BoraqColors.warningContainer,
                    borderRadius: BoraqRadius.control,
                  ),
                  child: Row(
                    spacing: BoraqSpacing.sm,
                    children: [
                      const Icon(
                        Icons.warning_amber_outlined,
                        size: 20,
                        color: BoraqColors.warning,
                      ),
                      Expanded(
                        child: Text(
                          warning,
                          style: BoraqText.labelLg.on(
                            BoraqColors.onWarningContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (failure case final failure?)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    failure,
                    style: BoraqText.bodyMd.on(BoraqColors.error),
                  ),
                ),
              Row(
                spacing: BoraqSpacing.sm,
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isBusy ? null : () => Navigator.pop(context),
                      child: const Text('تراجع'),
                    ),
                  ),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('confirm-trip-action'),
                      onPressed: isBusy ? null : _submit,
                      style: isStart
                          ? null
                          : FilledButton.styleFrom(
                              backgroundColor: BoraqColors.error,
                              foregroundColor: BoraqColors.onPrimary,
                            ),
                      child: Text(
                        isBusy
                            ? 'جاري الحفظ...'
                            : isStart
                            ? 'تأكيد البدء'
                            : 'تأكيد الإنهاء',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
