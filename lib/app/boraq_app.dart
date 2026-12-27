import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../core/theme/boraq_theme.dart';
import '../core/widgets/boraq_page_message.dart';
import '../features/auth/presentation/auth_controller.dart';

/// What the Boraq applications share: the session, the language
/// and the theme. Each brings its own screens in [router].
class BoraqApp extends StatelessWidget {
  const BoraqApp({
    super.key,
    required this.title,
    required this.router,
    this.theme,
    this.loading,
    this.overrides = const [],
  });

  final String title;
  final Provider<GoRouter> router;

  /// The dashboard's theme when null.
  final ThemeData? theme;

  /// Shown while the saved session is checked, instead of a plain message.
  final Widget? loading;

  /// Replaces the Supabase repositories, for the demo app and tests.
  final List<Override> overrides;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: overrides,
      observers: const [_FailureLog()],
      // Failed loads offer a retry button instead of repeating themselves.
      retry: (_, _) => null,
      child: _BoraqView(this),
    );
  }
}

final class _FailureLog extends ProviderObserver {
  const _FailureLog();

  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) => debugPrint('${context.provider} failed: $error\n$stackTrace');
}

class _BoraqView extends ConsumerStatefulWidget {
  const _BoraqView(this.app);

  final BoraqApp app;

  @override
  ConsumerState<_BoraqView> createState() => _BoraqViewState();
}

class _BoraqViewState extends ConsumerState<_BoraqView> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(authControllerProvider.select((it) => it.status));
    ref.listen(sessionProvider, (_, session) {
      if (session == null) _messengerKey.currentState?.clearSnackBars();
    });
    return MaterialApp.router(
      title: widget.app.title,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: widget.app.theme ?? BoraqTheme.light,
      routerConfig: ref.watch(widget.app.router),
      // Routing waits for the saved session, so that opening the address of a
      // screen does not pass through sign-in.
      builder: (_, router) => switch (status) {
        AuthStatus.restoring =>
          widget.app.loading ??
              const Scaffold(body: Center(child: BoraqPageMessage.loading())),
        AuthStatus.restoreFailed => Scaffold(
          body: Center(
            child: BoraqPageMessage.failure(
              onRetry: ref.read(authControllerProvider.notifier).retryRestore,
            ),
          ),
        ),
        _ => ReactiveFormConfig(
          validationMessages: {
            ValidationMessage.required: (_) => 'هذا الحقل مطلوب',
          },
          child: router!,
        ),
      },
    );
  }
}
