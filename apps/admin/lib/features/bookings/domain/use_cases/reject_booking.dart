import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';

import '../repositories/bookings_repository.dart';

class RejectBooking {
  const RejectBooking(this._repository);

  final BookingsRepository _repository;

  Future<void> call(Booking booking, String reason) async {
    if (reason.trim().isEmpty) {
      throw ArgumentError('A rejection needs a reason');
    }
    return _repository.rejectBooking(booking.id, reason.trim());
  }
}
