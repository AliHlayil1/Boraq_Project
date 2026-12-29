import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/forms/boraq_date_time_field.dart';
import 'package:boraq_shared/core/forms/boraq_dropdown_field.dart';
import 'package:boraq_shared/core/forms/boraq_text_field.dart';
import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_dialog.dart';
import 'package:boraq_shared/core/widgets/boraq_form_fields.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

import '../../domain/entities/trip_draft.dart';

import 'package:boraq_shared/features/trips/domain/entities/trips_overview.dart';

import '../trip_form.dart';
import 'rest_stops_field.dart';

String _refusalMessage(TripRefusal refusal) => switch (refusal) {
  TripRefusal.notAllowed => 'لا يملك حسابك صلاحية تنفيذ هذا التغيير',
  TripRefusal.busUnavailable => 'الحافلة المختارة لم تعد متاحة',
  TripRefusal.driverUnavailable => 'السائق المختار لم يعد متاحاً',
  TripRefusal.assistantUnavailable => 'المعاون المختار لم يعد متاحاً',
  TripRefusal.departureInPast => 'اختر موعداً لم يمضِ بعد',
  TripRefusal.tripNotScheduled =>
    'انطلقت الرحلة أو أُلغيت، فلم يعد تعديلها ممكناً',
  TripRefusal.tripHasBookings => 'لا يمكن تغيير المدن بعد حجز المقاعد',
};

enum TripFormResult { saved, cancelled }

/// Schedules a trip, or edits [trip]. Closes with what was done, or null when
/// dismissed.
class TripFormDialog extends StatefulWidget {
  const TripFormDialog({
    super.key,
    required this.overview,
    required this.day,
    required this.onSubmit,
    this.trip,
    this.onCancelTrip,
  });

  final TripsOverview overview;

  /// The day a new trip is proposed for.
  final DateTime day;
  final Trip? trip;
  final Future<void> Function(TripDraft draft) onSubmit;
  final Future<void> Function()? onCancelTrip;

  @override
  State<TripFormDialog> createState() => _TripFormDialogState();
}

class _TripFormDialogState extends State<TripFormDialog>
    with FormSubmission<TripFormDialog> {
  late final _form = TripForm(
    overview: widget.overview,
    day: widget.day,
    trip: widget.trip,
  );

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  String describeFailure(Object error) => error is TripRefusedException
      ? _refusalMessage(error.refusal)
      : 'تعذّر حفظ التغييرات، يرجى المحاولة مجدداً';

  Future<void> _submit() async {
    if (_form.group.invalid) {
      _form.group.markAllAsTouched();
      return;
    }
    final isSaved = await submit(() => widget.onSubmit(_form.draft));
    if (isSaved && mounted) Navigator.pop(context, TripFormResult.saved);
  }

  Future<void> _cancelTrip() async {
    final isConfirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _CancellationDialog(reference: widget.trip!.reference),
    );
    if (isConfirmed != true || !mounted) return;
    final isCancelled = await submit(widget.onCancelTrip!);
    if (isCancelled && mounted) {
      Navigator.pop(context, TripFormResult.cancelled);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _form.isEditing;
    return ReactiveForm(
      formGroup: _form.group,
      child: BoraqDialog(
        title: isEditing
            ? 'تعديل الرحلة ${BoraqFormat.ltr(widget.trip!.reference)}'
            : 'جدولة رحلة جديدة',
        onClose: isBusy ? null : () => Navigator.pop(context),
        children: [
          BoraqFieldGrid(fields: _fields()),
          RestStopsField(form: _form),
          if (isEditing)
            Text(
              _form.areCitiesLocked
                  ? 'لا يمكن تغيير الحافلة أو السائق بعد إنشاء الرحلة، ولا '
                        'المدن بعد حجز المقاعد.'
                  : 'لا يمكن تغيير الحافلة أو السائق بعد إنشاء الرحلة.',
              style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
            ),
          if (failure case final failure?)
            Text(failure, style: BoraqText.bodySm.on(BoraqColors.error)),
          const Divider(),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: BoraqSpacing.sm,
            runSpacing: BoraqSpacing.sm,
            children: [
              if (widget.onCancelTrip != null)
                TextButton(
                  key: const ValueKey('cancel-trip'),
                  onPressed: isBusy ? null : _cancelTrip,
                  style: TextButton.styleFrom(
                    foregroundColor: BoraqColors.error,
                    minimumSize: const Size(0, 38),
                  ),
                  child: const Text('إلغاء الرحلة'),
                ),
              OutlinedButton(
                onPressed: isBusy ? null : () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: Text(isEditing ? 'إغلاق' : 'إلغاء'),
              ),
              FilledButton(
                key: const ValueKey('submit-trip'),
                onPressed: isBusy ? null : _submit,
                child: Text(isEditing ? 'حفظ التعديلات' : 'إضافة إلى الجدول'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _fields() {
    final overview = widget.overview;
    final firstDate = overview.generatedAt;
    // Arrivals can fall just past the last departure day.
    final lastDate = firstDate.add(
      tripPlanningHorizon + const Duration(days: 7),
    );
    String priceMessage(Object _) => 'أدخل سعراً أكبر من صفر';
    return [
      BoraqDropdownField<String>(
        key: const ValueKey('trip-origin'),
        formControlName: TripForm.origin,
        label: 'مدينة الانطلاق',
        options: overview.cities,
        labelOf: (city) => city,
      ),
      BoraqDropdownField<String>(
        key: const ValueKey('trip-destination'),
        formControlName: TripForm.destination,
        label: 'مدينة الوصول',
        options: overview.cities,
        labelOf: (city) => city,
        formErrors: const {
          TripForm.sameCities: 'اختر مدينة مختلفة عن مدينة الانطلاق',
        },
      ),
      BoraqDateTimeField(
        formControlName: TripForm.departure,
        label: 'موعد الانطلاق (24 ساعة)',
        firstDate: firstDate,
        lastDate: lastDate,
        formErrors: const {TripForm.departurePassed: 'اختر موعداً لم يمضِ بعد'},
      ),
      BoraqDateTimeField(
        formControlName: TripForm.arrival,
        label: 'موعد الوصول المتوقع',
        firstDate: firstDate,
        lastDate: lastDate,
        formErrors: const {
          TripForm.arrivalTooEarly: 'يجب أن يكون الوصول بعد الانطلاق',
        },
      ),
      BoraqDropdownField<TripBus>(
        key: const ValueKey('trip-bus'),
        formControlName: TripForm.bus,
        label: 'الحافلة',
        options: overview.buses,
        labelOf: (bus) => '${bus.plate} • ${bus.name}',
      ),
      BoraqDropdownField<TripStaff>(
        key: const ValueKey('trip-driver'),
        formControlName: TripForm.driver,
        label: 'السائق',
        options: overview.drivers,
        labelOf: (driver) => driver.name,
      ),
      BoraqDropdownField<TripStaff>(
        key: const ValueKey('trip-assistant'),
        formControlName: TripForm.assistant,
        label: 'المعاون',
        options: overview.assistants,
        labelOf: (assistant) => assistant.name,
      ),
      BoraqLabelled(
        label: 'سعر التذكرة (ل.س)',
        child: BoraqTextField<int>(
          key: const ValueKey('trip-price'),
          formControlName: TripForm.price,
          suffixText: 'ل.س',
          validationMessages: {
            ValidationMessage.required: priceMessage,
            ValidationMessage.min: priceMessage,
          },
        ),
      ),
    ];
  }
}

/// Closes with true when the cancellation is confirmed.
class _CancellationDialog extends StatelessWidget {
  const _CancellationDialog({required this.reference});

  final String reference;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: BoraqColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BoraqRadius.card),
      title: const Text('إلغاء الرحلة؟'),
      content: Text(
        'ستُلغى الرحلة ${BoraqFormat.ltr(reference)} ولا يمكن التراجع عن ذلك. '
        'تُلغى حجوزاتها وتُعاد المبالغ المدفوعة كاملة.',
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('تراجع'),
        ),
        FilledButton(
          key: const ValueKey('confirm-cancel-trip'),
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(backgroundColor: BoraqColors.error),
          child: const Text('نعم، إلغاء الرحلة'),
        ),
      ],
    );
  }
}
