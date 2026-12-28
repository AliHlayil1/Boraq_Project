import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Loads a notifier's data again after changing it on the server.
mixin ReloadAfterChange<T> on AsyncNotifier<T> {
  Future<void> change(Future<void> Function() action) async {
    await action();
    await reload();
  }

  /// Never throws: after a successful save, only the screen itself reports
  /// that loading failed.
  Future<void> reload() async {
    if (!ref.mounted) return;
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {}
  }
}
