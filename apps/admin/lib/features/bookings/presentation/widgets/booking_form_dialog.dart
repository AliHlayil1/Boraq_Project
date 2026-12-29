import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/forms/boraq_dropdown_field.dart';
import 'package:boraq_shared/core/forms/boraq_text_field.dart';
import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_dialog.dart';
import 'package:boraq_shared/core/widgets/boraq_form_actions.dart';
import 'package:boraq_shared/core/widgets/boraq_form_fields.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';

import '../booking_form.dart';

import 'package:boraq_shared/features/bookings/presentation/booking_labels.dart';

import '../bookings_providers.dart';
import 'seat_picker.dart';

/// Books seats for a customer at the office. Closes with true once saved.
class BookingFormDialog extends ConsumerStatefulWidget {
  const BookingFormDialog({super.key, required this.onSubmit});

  final Future<void> Function(BookingDraft draft) onSubmit;

  @override
  ConsumerState<BookingFormDialog> createState() => _BookingFormDialogState();
}

class _BookingFormDialogState extends ConsumerState<BookingFormDialog>
    with FormSubmission<BookingFormDialog> {
  final _form = BookingForm();

  @override
  void initState() {
    super.initState();
    // Seats belong to one trip.
    _form.group
        .control(BookingForm.trip)
        .valueChanges
        .listen((_) => _form.clearSeats());
  }

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  String describeFailure(Object error) => describeBookingFailure(error);

  Future<void> _submit() async {
    if (_form.group.invalid) {
      _form.group.markAllAsTouched();
      return;
    }
    final draft = _form.draft;
    final isSaved = await submit(() => widget.onSubmit(draft));
    if (!mounted) return;
    if (isSaved) {
      Navigator.pop(context, true);
    } else {
      await _refreshSeats(draft.trip.trip.id);
    }
  }

  /// Someone else may have just taken a seat.
  Future<void> _refreshSeats(String tripId) async {
    try {
      final seats = await ref.refresh(tripSeatsProvider(tripId).future);
      if (mounted) _form.clearSeats(seats.taken);
    } catch (_) {
      // The seat picker shows that loading failed.
    }
  }

  @override
  Widget build(BuildContext context) {
    return ReactiveForm(
      formGroup: _form.group,
      child: BoraqDialog(
        title: 'حجز مكتبي جديد',
        onClose: isBusy ? null : () => Navigator.pop(context),
        maxWidth: 720,
        children: [
          BoraqAsyncView(
            value: ref.watch(bookableTripsProvider),
            onRetry: () => ref.invalidate(bookableTripsProvider),
            builder: _fields,
          ),
          BoraqFormActions(
            submitKey: const ValueKey('submit-booking'),
            submitLabel: 'تسجيل الحجز',
            isBusy: isBusy,
            failure: failure,
            onSubmit: _submit,
          ),
        ],
      ),
    );
  }

  Widget _fields(List<BookableTrip> trips) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.md,
      children: [
        BoraqFieldGrid(
          fields: [
            BoraqDropdownField<BookableTrip>(
              key: const ValueKey('booking-trip'),
              formControlName: BookingForm.trip,
              label: 'الرحلة',
              options: trips,
              labelOf: (option) =>
                  '${option.trip.route} • '
                  '${BoraqFormat.dateAndTime(option.trip.departureAt)}',
            ),
            BoraqDropdownField<PaymentMethod>(
              key: const ValueKey('booking-method'),
              formControlName: BookingForm.method,
              label: 'طريقة الدفع',
              options: PaymentMethod.values,
              labelOf: paymentMethodLabel,
            ),
          ],
        ),
        const Divider(),
        ReactiveFormArray<Map<String, Object?>>(
          formArray: _form.passengers,
          builder: (context, passengers, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: BoraqSpacing.md,
            children: [
              for (final (index, passenger) in passengers.controls.indexed)
                ReactiveForm(
                  key: ObjectKey(passenger),
                  formGroup: passenger as FormGroup,
                  child: _PassengerFields(
                    index: index,
                    onRemove: passengers.controls.length == 1
                        ? null
                        : () => _form.removePassenger(index),
                  ),
                ),
              if (_form.canAddPassenger)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    key: const ValueKey('add-passenger'),
                    onPressed: _form.addPassenger,
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('إضافة مسافر'),
                  ),
                ),
            ],
          ),
        ),
        const Divider(),
        ReactiveFormConsumer(
          builder: (context, _, _) {
            final trip = _form.chosenTrip;
            if (trip == null) {
              return Text(
                'اختر الرحلة لعرض المقاعد الشاغرة.',
                style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
              );
            }
            final count = _form.passengers.controls.length;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: BoraqSpacing.md,
              children: [
                const BoraqSectionTitle(
                  title: 'المقاعد',
                  subtitle:
                      'اختر مقعداً لكل مسافر. من لا تختار له مقعداً يحصل على '
                      'أول مقعد شاغر.',
                ),
                SeatPicker(
                  tripId: trip.trip.id,
                  picked: _form.chosenSeats,
                  onPick: _form.toggleSeat,
                ),
                Text(
                  'الإجمالي: ${BoraqFormat.syp(trip.priceSyp * count)}'
                  ' (${BoraqFormat.passengers(count)})',
                  style: BoraqText.titleMd.on(BoraqColors.primary),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _PassengerFields extends StatelessWidget {
  const _PassengerFields({required this.index, required this.onRemove});

  final int index;

  /// Null for the only passenger.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    Widget field(String key, String control, String label, {bool ltr = true}) =>
        BoraqLabelled(
          label: label,
          child: BoraqTextField<String>(
            key: ValueKey('passenger-$key-$index'),
            formControlName: control,
            textDirection: ltr ? TextDirection.ltr : null,
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.sm,
      children: [
        Row(
          children: [
            Expanded(
              child: ReactiveValueListenableBuilder<String>(
                formControlName: BookingForm.seat,
                builder: (context, seat, _) => Text(
                  'المسافر ${index + 1} • '
                  '${seat.value == null ? 'مقعد تلقائي' : 'المقعد ${seat.value}'}',
                  style: BoraqText.labelLg.on(BoraqColors.onSurface),
                ),
              ),
            ),
            if (onRemove != null)
              IconButton(
                key: ValueKey('remove-passenger-$index'),
                tooltip: 'حذف المسافر ${index + 1}',
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline, size: 20),
                color: BoraqColors.onSurfaceVariant,
              ),
          ],
        ),
        field('name', BookingForm.name, 'الاسم الكامل', ltr: false),
        BoraqFieldGrid(
          fields: [
            field('phone', BookingForm.phone, 'رقم الهاتف'),
            field('id', BookingForm.nationalId, 'الرقم الوطني'),
          ],
        ),
      ],
    );
  }
}
