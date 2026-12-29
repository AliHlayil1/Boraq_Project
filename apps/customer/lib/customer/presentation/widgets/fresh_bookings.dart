import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../customer_providers.dart';

/// Loads the bookings again whenever the page opens, because the company
/// answers in the meantime.
mixin FreshBookings<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted || ref.read(customerBookingsProvider).isLoading) return;
      unawaited(ref.read(customerBookingsProvider.notifier).reload());
    });
  }
}
