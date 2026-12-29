import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/forms/boraq_text_field.dart';
import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_async_view.dart';
import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_empty_state.dart';
import 'package:boraq_shared/core/widgets/boraq_form_fields.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';
import 'package:boraq_shared/core/widgets/boraq_note.dart';
import 'package:boraq_shared/core/widgets/boraq_notice.dart';
import 'package:boraq_shared/core/widgets/boraq_seat_map.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';

import '../../domain/customer_trip.dart';
import '../customer_messages.dart';
import '../customer_providers.dart';
import '../customer_router.dart';
import '../widgets/seat_legend.dart';
import '../widgets/trip_card.dart';
import '../widgets/unavailable_feature.dart';
import 'booking_step_page.dart';
import 'customer_booking_form.dart';

enum _Step { seats, passengers, summary }

/// The first three steps of a booking. The fourth, paying, has a page of its
/// own, because by then the booking exists and can also be paid later.
class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({super.key, required this.tripId});

  final String tripId;

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen>
    with FormSubmission<BookingScreen> {
  final _form = CustomerBookingForm();
  var _step = _Step.seats;

  /// Whether the first passenger is the account's owner.
  var _isForSelf = true;
  var _wasFilled = false;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  String describeFailure(Object error) => error is BookingRefusedException
      ? describeCustomerFailure(error)
      // The answer may have been lost after the booking was made.
      : 'تعذّر إتمام الحجز. راجع «حجوزاتي» قبل المحاولة مجدداً، فقد يكون '
            'الحجز سُجّل.';

  void _back() => setState(() => _step = _Step.values[_step.index - 1]);

  void _fillSelf(bool isForSelf) {
    final session = ref.read(sessionProvider);
    final first = _form.passengerAt(0);
    first.control(CustomerBookingForm.name).value = isForSelf
        ? session?.userName
        : null;
    first.control(CustomerBookingForm.phone).value = isForSelf
        ? session?.userPhone
        : null;
    setState(() => _isForSelf = isForSelf);
  }

  void _toPassengers() {
    _form.syncPassengers();
    if (!_wasFilled) {
      _wasFilled = true;
      _fillSelf(true);
    }
    setState(() => _step = _Step.passengers);
  }

  void _toSummary() {
    if (_form.group.invalid) {
      _form.group.markAllAsTouched();
      showBoraqNotice(context, 'أكمل بيانات جميع المسافرين');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _step = _Step.summary);
  }

  void _toggleSeat(String number) {
    if (_form.toggleSeat(number)) {
      setState(() {});
    } else {
      showBoraqNotice(context, 'الحد الأقصى للحجز الواحد هو 6 مقاعد فقط');
    }
  }

  void _removePassenger(int index) {
    _form.removePassenger(index);
    // The next passenger is someone else.
    setState(() => _isForSelf = _isForSelf && index > 0);
  }

  Future<void> _create() async {
    late String bookingId;
    BookingRefusal? refusal;
    final isSaved = await submit(() async {
      try {
        bookingId = await ref
            .read(customerBookingsProvider.notifier)
            .create(widget.tripId, _form.drafts);
      } on BookingRefusedException catch (error) {
        refusal = error.refusal;
        rethrow;
      }
    });
    if (!mounted) return;
    if (isSaved) {
      context.pushReplacement(CustomerPaths.pay(bookingId));
      return;
    }
    if (refusal != BookingRefusal.seatTaken &&
        refusal != BookingRefusal.noSeatsLeft) {
      return;
    }
    // Shows who was faster, and lets the customer choose again.
    try {
      final details = await ref.refresh(
        tripDetailsProvider(widget.tripId).future,
      );
      if (!mounted) return;
      _form.dropSeats(details?.trip.seats.taken ?? const {});
    } catch (error) {
      debugPrint('Loading the seats again failed: $error');
    }
    if (mounted) setState(() => _step = _Step.seats);
  }

  @override
  Widget build(BuildContext context) {
    final provider = tripDetailsProvider(widget.tripId);
    final value = ref.watch(provider);
    final trip = value.value?.trip;
    if (trip == null) {
      return BoraqMobilePage(
        title: 'حجز الرحلة',
        children: [
          BoraqAsyncView(
            value: value,
            onRetry: () => ref.invalidate(provider),
            builder: (_) => const BoraqEmptyState(
              icon: Icons.event_busy_outlined,
              title: 'لم تعد هذه الرحلة متاحة',
              message: 'انطلقت أو أُلغيت أو توقف الحجز عليها.',
            ),
          ),
        ],
      );
    }
    return PopScope(
      canPop: _step == _Step.seats && !isBusy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !isBusy) _back();
      },
      child: switch (_step) {
        _Step.seats => _seats(trip),
        _Step.passengers => _passengers(trip),
        _Step.summary => _summary(trip),
      },
    );
  }

  Widget _seats(CustomerTrip trip) {
    final free = trip.seats.freeCount;
    final max = free < BookingDraft.maxPassengers
        ? free
        : BookingDraft.maxPassengers;
    final count = _form.count;
    return BookingStepPage(
      step: 1,
      title: 'اختيار المقاعد',
      subtitle:
          'من ${trip.trip.origin} إلى ${trip.trip.destination} • '
          'الحد الأقصى ${BookingDraft.maxPassengers} مقاعد',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.sm,
        children: [
          FactLine(
            label: _form.isAutomatic
                ? 'تحديد تلقائي: ${BoraqFormat.seats(count)}'
                : _form.seats.isEmpty
                ? 'لم تختر مقعداً بعد'
                : 'المقاعد: ${_form.seats.join('، ')}',
            value: BoraqFormat.syp(trip.priceSyp * count),
            isStrong: true,
          ),
          FilledButton(
            key: const ValueKey('to-passengers'),
            onPressed: count == 0 || count > max ? null : _toPassengers,
            child: const Text('متابعة بيانات المسافرين'),
          ),
        ],
      ),
      children: [
        if (failure case final failure?)
          BoraqNote(text: failure, tone: BoraqTone.error),
        SegmentedButton<bool>(
          key: const ValueKey('seat-mode'),
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('أختار المقاعد')),
            ButtonSegment(value: true, label: Text('اختيار تلقائي')),
          ],
          selected: {_form.isAutomatic},
          onSelectionChanged: (mode) =>
              setState(() => _form.setAutomatic(mode.single)),
        ),
        if (_form.isAutomatic)
          BoraqCard(
            padding: const EdgeInsets.all(BoraqSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                const BoraqSectionTitle(
                  title: 'عدد المسافرين',
                  subtitle:
                      'نحدد لكل مسافر مقعداً شاغراً عند تسجيل الحجز، ويمكنك '
                      'تغييره لاحقاً.',
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: BoraqSpacing.lg,
                  children: [
                    IconButton.outlined(
                      key: const ValueKey('fewer'),
                      tooltip: 'إنقاص',
                      onPressed: count <= 1
                          ? null
                          : () => setState(
                              () => _form.setAutomaticCount(count - 1),
                            ),
                      icon: const Icon(Icons.remove),
                    ),
                    Text(
                      '$count',
                      style: BoraqText.displayMd.on(BoraqColors.primary),
                    ),
                    IconButton.outlined(
                      key: const ValueKey('more'),
                      tooltip: 'زيادة',
                      onPressed: count >= max
                          ? null
                          : () => setState(
                              () => _form.setAutomaticCount(count + 1),
                            ),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          BoraqCard(
            padding: const EdgeInsets.all(BoraqSpacing.md),
            child: Column(
              spacing: BoraqSpacing.md,
              children: [
                const SeatLegend(),
                BoraqSeatMap(
                  layout: trip.seats.layout,
                  taken: trip.seats.taken,
                  picked: _form.seats.toSet(),
                  onPickSeat: (seat) => _toggleSeat(seat.number),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _passengers(CustomerTrip trip) {
    return BookingStepPage(
      step: 2,
      title: 'بيانات المسافرين',
      subtitle: [
        BoraqFormat.passengers(_form.passengerCount),
        if (!_form.isAutomatic) 'المقاعد: ${_form.seats.join('، ')}',
      ].join(' • '),
      bottom: SizedBox(
        width: double.infinity,
        child: FilledButton(
          key: const ValueKey('to-summary'),
          onPressed: _toSummary,
          child: const Text('مراجعة ملخص الحجز'),
        ),
      ),
      children: [
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 8, 4),
          decoration: const BoxDecoration(
            color: BoraqColors.primaryContainer,
            borderRadius: BoraqRadius.card,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'أنا المسافر الأول',
                  style: BoraqText.labelLg.on(BoraqColors.primary),
                ),
              ),
              Switch(
                key: const ValueKey('for-self'),
                value: _isForSelf,
                onChanged: _fillSelf,
              ),
            ],
          ),
        ),
        const BoraqNote(
          text:
              'تأكد من البيانات كما في الوثائق الشخصية، فلا يمكن تعديلها بعد '
              'الحجز.',
        ),
        ReactiveForm(
          formGroup: _form.group,
          child: Column(
            spacing: BoraqSpacing.md,
            children: [
              for (var index = 0; index < _form.passengerCount; index++)
                _PassengerCard(
                  key: ObjectKey(_form.passengerAt(index)),
                  index: index,
                  seat: _form.seatOf(index),
                  form: _form.passengerAt(index),
                  onRemove: _form.passengerCount == 1
                      ? null
                      : () => _removePassenger(index),
                ),
            ],
          ),
        ),
        if (_form.passengerCount < BookingDraft.maxPassengers)
          OutlinedButton.icon(
            key: const ValueKey('add-passenger'),
            onPressed: _back,
            icon: const Icon(Icons.person_add_alt, size: 20),
            label: const Text('إضافة مسافر أو تغيير المقاعد'),
          ),
      ],
    );
  }

  Widget _summary(CustomerTrip trip) {
    final passengers = _form.drafts;
    return BookingStepPage(
      step: 3,
      title: 'ملخص الحجز',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.sm,
        children: [
          if (failure case final failure?)
            Semantics(
              liveRegion: true,
              child: Text(
                failure,
                style: BoraqText.bodySm.on(BoraqColors.error),
              ),
            ),
          FilledButton(
            key: const ValueKey('to-payment'),
            onPressed: isBusy ? null : _create,
            child: Text(isBusy ? 'جاري حجز المقاعد...' : 'المتابعة إلى الدفع'),
          ),
        ],
      ),
      children: [
        BoraqCard(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(
                trip.companyName,
                style: BoraqText.titleMd.on(BoraqColors.primary),
              ),
              Text(
                BoraqFormat.longDate(trip.trip.departureAt),
                style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
              ),
              const Divider(),
              TripTimes(trip: trip),
            ],
          ),
        ),
        BoraqCard(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              const BoraqSectionTitle(title: 'المسافرون والمقاعد'),
              for (final (index, passenger) in passengers.indexed) ...[
                if (index > 0) const Divider(),
                Row(
                  spacing: BoraqSpacing.sm,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            passenger.name.trim(),
                            style: BoraqText.labelLg.on(BoraqColors.onSurface),
                          ),
                          for (final detail in [
                            passenger.phone,
                            passenger.nationalId,
                          ])
                            Text(
                              BoraqFormat.ltr(detail.trim()),
                              style: BoraqText.bodySm.on(
                                BoraqColors.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    BoraqBadge(
                      label: passenger.seatNumber == null
                          ? 'مقعد تلقائي'
                          : 'مقعد ${passenger.seatNumber}',
                      tone: BoraqTone.info,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        BoraqCard(
          padding: const EdgeInsets.all(BoraqSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              const BoraqSectionTitle(title: 'تفاصيل السعر'),
              FactLine(
                label: 'سعر المقعد',
                value: BoraqFormat.syp(trip.priceSyp),
              ),
              FactLine(
                label: 'عدد المسافرين',
                value: BoraqFormat.passengers(passengers.length),
              ),
              const FactLine(label: 'العملة', value: 'الليرة السورية'),
              const Divider(),
              FactLine(
                label: 'المبلغ الإجمالي',
                value: BoraqFormat.syp(trip.priceSyp * passengers.length),
                isStrong: true,
              ),
            ],
          ),
        ),
        const UnavailableNote(UnavailableFeature.otherCurrencies),
      ],
    );
  }
}

class _PassengerCard extends StatelessWidget {
  const _PassengerCard({
    super.key,
    required this.index,
    required this.seat,
    required this.form,
    required this.onRemove,
  });

  final int index;
  final String? seat;
  final FormGroup form;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return BoraqCard(
      padding: const EdgeInsets.all(BoraqSpacing.md),
      child: ReactiveForm(
        formGroup: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Row(
              spacing: BoraqSpacing.sm,
              children: [
                Expanded(
                  child: Text(
                    'المسافر ${index + 1}',
                    style: BoraqText.titleMd.on(BoraqColors.onSurface),
                  ),
                ),
                BoraqBadge(
                  label: seat == null ? 'مقعد تلقائي' : 'مقعد $seat',
                  tone: BoraqTone.info,
                ),
                if (onRemove != null)
                  IconButton(
                    key: ValueKey('remove-passenger-$index'),
                    tooltip: 'حذف المسافر ${index + 1}',
                    onPressed: onRemove,
                    color: BoraqColors.error,
                    icon: const Icon(Icons.delete_outline, size: 20),
                  ),
              ],
            ),
            for (final (field, label, isLtr) in const [
              (CustomerBookingForm.name, 'الاسم الكامل', false),
              (CustomerBookingForm.phone, 'رقم الهاتف', true),
              (CustomerBookingForm.nationalId, 'الرقم الوطني', true),
            ])
              BoraqLabelled(
                label: label,
                child: BoraqTextField<String>(
                  key: ValueKey('passenger-$index-$field'),
                  formControlName: field,
                  textDirection: isLtr ? TextDirection.ltr : null,
                  textInputAction: TextInputAction.next,
                  keyboardType: switch (field) {
                    CustomerBookingForm.phone => TextInputType.phone,
                    CustomerBookingForm.nationalId => TextInputType.number,
                    _ => TextInputType.name,
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
