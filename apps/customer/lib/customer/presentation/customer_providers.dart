import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:boraq_shared/core/data/reload_after_change.dart';
import 'package:boraq_shared/core/time/syria_time.dart';
import 'package:boraq_shared/features/auth/presentation/auth_controller.dart';
import 'package:boraq_shared/features/bookings/domain/entities/booking_draft.dart';
import 'package:boraq_shared/features/trips/domain/entities/trip.dart';

import '../data/customer_data_providers.dart';
import '../domain/customer_trip.dart';

/// The time in Syria.
final clockProvider = Provider<DateTime Function()>((_) => SyriaTime.now);

/// Whether this device has shown the welcome page, and how to remember it.
class WelcomeMemory {
  const WelcomeMemory({required this.isSeen, required this.markSeen});

  final bool isSeen;
  final Future<void> Function() markSeen;
}

final welcomeMemoryProvider = Provider<WelcomeMemory>(
  (_) => WelcomeMemory(isSeen: true, markSeen: () async {}),
);

final companiesProvider = FutureProvider.autoDispose<List<TravelCompany>>(
  (ref) => ref.watch(customerRepositoryProvider).loadCompanies(),
);

final tripSearchProvider = FutureProvider.autoDispose
    .family<List<CustomerTrip>, TripSearch>(
      (ref, search) =>
          ref.watch(customerRepositoryProvider).searchTrips(search),
    );

/// A trip on offer, or null once it no longer is.
final tripDetailsProvider = FutureProvider.autoDispose
    .family<TripDetails?, String>(
      (ref, tripId) => ref.watch(customerRepositoryProvider).loadTrip(tripId),
    );

/// The signed-in customer's bookings; none for visitors.
final customerBookingsProvider =
    AsyncNotifierProvider<CustomerBookingsController, List<CustomerBooking>>(
      CustomerBookingsController.new,
    );

class CustomerBookingsController extends AsyncNotifier<List<CustomerBooking>>
    with ReloadAfterChange<List<CustomerBooking>> {
  @override
  Future<List<CustomerBooking>> build() async {
    // Another user must never see them.
    final isSignedIn = ref.watch(
      sessionProvider.select((session) => session != null),
    );
    if (!isSignedIn) return const [];
    return ref.watch(customerRepositoryProvider).loadBookings();
  }

  /// Returns the new booking's id. The list is loaded again even on failure:
  /// the answer may have been lost after the booking was made.
  Future<String> create(String tripId, List<PassengerDraft> passengers) async {
    try {
      return await ref
          .read(customerRepositoryProvider)
          .createBooking(tripId, passengers);
    } finally {
      await reload();
    }
  }

  Future<void> pay(String bookingId, {required bool succeeds}) => change(
    () => ref
        .read(customerRepositoryProvider)
        .payBooking(bookingId, succeeds: succeeds),
  );

  Future<void> changeSeat(String passengerId, String seatNumber) => change(
    () => ref
        .read(customerRepositoryProvider)
        .changeSeat(passengerId, seatNumber),
  );

  Future<void> requestCancellation(String bookingId) => change(
    () => ref.read(customerRepositoryProvider).requestCancellation(bookingId),
  );
}

/// The breaks of a booked trip, which may no longer be on offer.
final restStopsProvider = FutureProvider.autoDispose
    .family<List<RestStop>, String>(
      (ref, tripId) =>
          ref.watch(customerRepositoryProvider).loadRestStops(tripId),
    );
