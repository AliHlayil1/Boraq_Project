import '../../../core/widgets/boraq_badge.dart';
import '../domain/entities/booking.dart';
import '../domain/entities/booking_draft.dart';

String bookingStatusLabel(BookingStatus status) => switch (status) {
  BookingStatus.pending => 'قيد المراجعة',
  BookingStatus.confirmed => 'مؤكد',
  BookingStatus.rejected => 'مرفوض',
  BookingStatus.cancelled => 'ملغى',
};

BoraqTone bookingStatusTone(BookingStatus status) => switch (status) {
  BookingStatus.pending => BoraqTone.warning,
  BookingStatus.confirmed => BoraqTone.success,
  BookingStatus.rejected || BookingStatus.cancelled => BoraqTone.error,
};

String bookingSourceLabel(BookingSource source) => switch (source) {
  BookingSource.customer => 'تطبيق العميل',
  BookingSource.office => 'حجز مكتبي',
};

String paymentMethodLabel(PaymentMethod method) => switch (method) {
  PaymentMethod.cash => 'نقدي',
  PaymentMethod.electronic => 'إلكتروني',
};

String paymentStatusLabel(PaymentStatus status) => switch (status) {
  PaymentStatus.pending => 'بانتظار الدفع',
  PaymentStatus.paid => 'مدفوع',
  PaymentStatus.failed => 'لم يكتمل',
  PaymentStatus.refunded => 'مُسترد',
};

BoraqTone paymentStatusTone(PaymentStatus status) => switch (status) {
  PaymentStatus.pending => BoraqTone.warning,
  PaymentStatus.paid => BoraqTone.success,
  PaymentStatus.failed => BoraqTone.error,
  PaymentStatus.refunded => BoraqTone.info,
};

String describeBookingFailure(Object error) => switch (error) {
  BookingRefusedException(:final refusal) => switch (refusal) {
    BookingRefusal.notAllowed => 'لا يملك حسابك صلاحية تنفيذ هذا التغيير',
    BookingRefusal.tripUnavailable =>
      'الرحلة لم تعد متاحة، فقد انطلقت أو أُلغيت',
    BookingRefusal.bookingsStopped =>
      'أوقفت إدارة منصة بُراق الحجوزات الجديدة لشركتك',
    BookingRefusal.seatTaken => 'المقعد المختار لم يعد متاحاً، اختر مقعداً آخر',
    BookingRefusal.noSeatsLeft => 'لا توجد مقاعد شاغرة كافية في هذه الرحلة',
    BookingRefusal.bookingChanged =>
      'تغيّرت حالة الحجز في هذه الأثناء، راجع بياناته الحالية',
    BookingRefusal.alreadyBoarded =>
      'صعد المسافر إلى الحافلة ولا يمكن تغيير مقعده',
  },
  _ => 'تعذّر حفظ التغييرات، يرجى المحاولة مجدداً',
};
