import 'package:boraq_shared/core/widgets/boraq_badge.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

import '../domain/customer_trip.dart';

/// Why a change was refused, as the customer should read it.
String describeCustomerFailure(Object error) => switch (error) {
  BookingRefusedException(:final refusal) => switch (refusal) {
    BookingRefusal.notAllowed => 'لا يمكن لحسابك تنفيذ هذا الإجراء',
    BookingRefusal.tripUnavailable =>
      'الرحلة لم تعد متاحة، فقد انطلقت أو أُلغيت',
    BookingRefusal.bookingsStopped =>
      'أوقفت شركة النقل استقبال الحجوزات الجديدة',
    BookingRefusal.seatTaken => 'أحد المقاعد لم يعد متاحاً، اختر مقعداً آخر',
    BookingRefusal.noSeatsLeft => 'لا توجد مقاعد شاغرة كافية في هذه الرحلة',
    BookingRefusal.bookingChanged => 'تغيّرت حالة الحجز، راجع بياناته الحالية',
    BookingRefusal.alreadyBoarded =>
      'صعد المسافر إلى الحافلة ولا يمكن تغيير مقعده',
  },
  _ => 'تعذّر الاتصال بالخادم، تحقق من الإنترنت وحاول مجدداً',
};

/// Where the booking stands, taking its payment and trip into account.
(String, BoraqTone) customerBookingState(CustomerBooking booking) {
  final trip = booking.trip.trip.status;
  return switch (booking.booking.status) {
    BookingStatus.rejected => ('مرفوض', BoraqTone.error),
    BookingStatus.cancelled => ('ملغى', BoraqTone.error),
    _ when booking.booking.hasCancellationRequest => (
      'طلب إلغاء قيد المراجعة',
      BoraqTone.warning,
    ),
    BookingStatus.pending when booking.booking.isPaid => (
      'بانتظار تأكيد الشركة',
      BoraqTone.warning,
    ),
    BookingStatus.pending => ('بانتظار الدفع', BoraqTone.warning),
    BookingStatus.confirmed when trip == TripStatus.completed => (
      'رحلة مكتملة',
      BoraqTone.info,
    ),
    BookingStatus.confirmed when trip == TripStatus.ongoing => (
      'الرحلة جارية',
      BoraqTone.accent,
    ),
    BookingStatus.confirmed => ('مؤكد', BoraqTone.success),
  };
}

String seatNumbers(Booking booking) =>
    [for (final passenger in booking.passengers) ?passenger.seatNumber]
        .join('، ');
