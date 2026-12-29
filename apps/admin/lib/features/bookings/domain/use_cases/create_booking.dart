import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';

import '../repositories/bookings_repository.dart';

class CreateBooking {
  const CreateBooking(this._repository);

  final BookingsRepository _repository;

  Future<void> call(BookingDraft draft) async {
    if (!draft.isValid) {
      throw ArgumentError(
        'A booking needs one to six complete passengers on different seats',
      );
    }
    return _repository.createBooking(draft);
  }
}
