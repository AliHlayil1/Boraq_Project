import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'boraq_page_message.dart';

/// Shows loaded data, or its loading or failure state.
class BoraqAsyncView<T> extends StatelessWidget {
  const BoraqAsyncView({
    super.key,
    required this.value,
    required this.onRetry,
    required this.builder,
  });

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    return value.when(
      // Refreshing after a change keeps the data; a retry shows progress.
      skipLoadingOnRefresh: !value.hasError,
      data: builder,
      loading: () => const BoraqPageMessage.loading(),
      error: (_, _) => BoraqPageMessage.failure(onRetry: onRetry),
    );
  }
}
