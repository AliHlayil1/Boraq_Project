import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/reload_after_change.dart';
import 'package:boraq_shared/core/navigation/admin_destination.dart';
import 'package:boraq_shared/core/navigation/search_query.dart';
import 'package:boraq_shared/core/time/boraq_period.dart';

import '../data/bookings_repository_provider.dart';

import 'package:boraq_shared/features/bookings/domain/entities/booking.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';

import '../domain/repositories/bookings_repository.dart';
import '../domain/use_cases/create_booking.dart';
import '../domain/use_cases/reject_booking.dart';

/// What the table shows. Null means any status or payment method.
typedef BookingsFilter = ({BookingStatus? status, PaymentMethod? method});

final bookingsFilterProvider =
    NotifierProvider.autoDispose<BookingsFilterController, BookingsFilter>(
      BookingsFilterController.new,
    );

class BookingsFilterController extends Notifier<BookingsFilter> {
  @override
  BookingsFilter build() => (status: null, method: null);

  void showStatus(BookingStatus? status) =>
      state = (status: status, method: state.method);

  void showMethod(PaymentMethod? method) =>
      state = (status: state.status, method: method);

  void showAll() => state = (status: null, method: null);
}

final bookingsProvider =
    AsyncNotifierProvider.autoDispose<BookingsController, BookingsOverview>(
      BookingsController.new,
    );

/// Loads the chosen period, again whenever another one is chosen, and changes
/// bookings.
class BookingsController extends AsyncNotifier<BookingsOverview>
    with ReloadAfterChange {
  BookingsRepository get _repository => ref.read(bookingsRepositoryProvider);

  @override
  Future<BookingsOverview> build() => ref
      .watch(bookingsRepositoryProvider)
      .loadBookings(ref.watch(periodProvider(AdminDestination.bookings)));

  Future<void> create(BookingDraft draft) async {
    await CreateBooking(_repository)(draft);
    if (!ref.mounted) return;
    // The new booking must not be hidden by an earlier filter.
    ref.read(bookingsFilterProvider.notifier).showAll();
    await reload();
  }

  Future<void> confirm(Booking booking) =>
      _review(() => _repository.confirmBooking(booking.id));

  Future<void> reject(Booking booking, String reason) =>
      _review(() => RejectBooking(_repository)(booking, reason));

  Future<void> resolveCancellation(Booking booking, {required bool approve}) =>
      _review(
        () => _repository.resolveCancellation(booking.id, approve: approve),
      );

  Future<void> pay(Booking booking, {required bool succeeds}) =>
      _review(() => _repository.payBooking(booking.id, succeeds: succeeds));

  Future<void> changeSeat(BookingPassenger passenger, String seatNumber) =>
      _review(() => _repository.changeSeat(passenger.id, seatNumber));

  /// A refusal usually means that the booking has changed, so it reloads too.
  Future<void> _review(Future<void> Function() action) async {
    try {
      await change(action);
    } on BookingRefusedException {
      await reload();
      rethrow;
    }
  }
}

/// The bookings left by the filter and the search, those to review first.
final visibleBookingsProvider = Provider.autoDispose<List<Booking>>((ref) {
  final bookings =
      ref.watch(bookingsProvider).value?.bookings ?? const <Booking>[];
  final (:status, :method) = ref.watch(bookingsFilterProvider);
  final query = ref.watch(searchQueryProvider(AdminDestination.bookings));
  final visible = [
    for (final booking in bookings)
      if ((status == null || booking.status == status) &&
          (method == null || booking.lastPayment?.method == method) &&
          booking.matches(query))
        booking,
  ];
  return [
    ...visible.where((booking) => booking.needsReview),
    ...visible.where((booking) => !booking.needsReview),
  ];
});

final bookableTripsProvider = FutureProvider.autoDispose<List<BookableTrip>>(
  (ref) => ref.watch(bookingsRepositoryProvider).loadBookableTrips(),
);

final tripSeatsProvider = FutureProvider.autoDispose.family<TripSeats, String>(
  (ref, tripId) => ref.watch(bookingsRepositoryProvider).loadSeats(tripId),
);
