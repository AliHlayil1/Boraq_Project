import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'admin_destination.dart';

/// The screens that exist so far; the first one is home.
final builtDestinationsProvider = Provider<List<AdminDestination>>(
  (ref) => const [
    AdminDestination.dashboard,
    AdminDestination.trips,
    AdminDestination.bookings,
    AdminDestination.passengers,
    AdminDestination.buses,
    AdminDestination.drivers,
    AdminDestination.employees,
    AdminDestination.payments,
    AdminDestination.expenses,
    AdminDestination.reports,
  ],
);

/// Goes to [destination], or says that its screen is still to come.
void openDestination(
  BuildContext context,
  WidgetRef ref,
  AdminDestination destination,
) {
  if (ref.read(builtDestinationsProvider).contains(destination)) {
    context.go(destination.path);
    return;
  }
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          'شاشة «${destination.label}» قيد التطوير وستتوفر قريباً.',
        ),
      ),
    );
}
