import 'package:material_ui/material_ui.dart';

import '../core/navigation/admin_destination.dart';
import '../core/session/admin_session.dart';
import '../core/theme/boraq_theme.dart';
import '../core/widgets/boraq_page_message.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/auth/presentation/sign_in_screen.dart';
import '../features/buses/domain/repositories/buses_repository.dart';
import '../features/buses/presentation/buses_screen.dart';
import '../features/dashboard/domain/repositories/dashboard_repository.dart';
import '../features/dashboard/domain/use_cases/load_dashboard.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/trips/domain/repositories/trips_repository.dart';
import '../features/trips/presentation/trips_screen.dart';

/// Shows the sign-in screen, or the company dashboard once signed in.
class BoraqApp extends StatefulWidget {
  const BoraqApp({
    super.key,
    required this.authRepository,
    required this.tripsRepository,
    required this.busesRepository,
    this.dashboardRepository,
  });

  final AuthRepository authRepository;
  final TripsRepository tripsRepository;
  final BusesRepository busesRepository;

  /// Null until the dashboard has real figures to show.
  final DashboardRepository? dashboardRepository;

  @override
  State<BoraqApp> createState() => _BoraqAppState();
}

class _BoraqAppState extends State<BoraqApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final _auth = AuthController(widget.authRepository);
  late var _destination = _home;

  AdminDestination get _home => widget.dashboardRepository == null
      ? AdminDestination.trips
      : AdminDestination.dashboard;

  @override
  void initState() {
    super.initState();
    _auth
      ..addListener(_onAuthChanged)
      ..restore();
  }

  @override
  void dispose() {
    _auth.dispose();
    super.dispose();
  }

  /// Leaves nothing of an ended session on screen for the next user.
  void _onAuthChanged() {
    if (_auth.status != AuthStatus.signedOut) return;
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    _messengerKey.currentState?.clearSnackBars();
    _destination = _home;
  }

  void _navigate(AdminDestination destination) {
    if (destination == _home ||
        destination == AdminDestination.trips ||
        destination == AdminDestination.buses) {
      setState(() => _destination = destination);
      return;
    }
    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'شاشة «${destination.label}» قيد التطوير وستتوفر قريباً.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'بُراق | إدارة النقل بين المحافظات',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: BoraqTheme.light,
      home: ListenableBuilder(
        listenable: _auth,
        builder: (context, _) => switch (_auth.status) {
          AuthStatus.restoring => const Scaffold(
            body: Center(child: BoraqPageMessage.loading()),
          ),
          AuthStatus.restoreFailed => Scaffold(
            body: Center(
              child: BoraqPageMessage.failure(onRetry: _auth.restore),
            ),
          ),
          AuthStatus.signedOut || AuthStatus.signingIn => SignInScreen(
            isBusy: _auth.status == AuthStatus.signingIn,
            failure: _auth.failure,
            onSubmit: (email, password) =>
                _auth.signIn(email: email, password: password),
          ),
          AuthStatus.signedIn => _screen(_auth.session!),
        },
      ),
    );
  }

  Widget _screen(AdminSession session) {
    final dashboard = widget.dashboardRepository;
    if (dashboard != null && _destination == AdminDestination.dashboard) {
      return DashboardScreen(
        session: session,
        loadDashboard: LoadDashboard(dashboard),
        onNavigate: _navigate,
        onSignOut: _auth.signOut,
      );
    }
    if (_destination == AdminDestination.buses) {
      return BusesScreen(
        session: session,
        repository: widget.busesRepository,
        onNavigate: _navigate,
        onSignOut: _auth.signOut,
      );
    }
    return TripsScreen(
      session: session,
      repository: widget.tripsRepository,
      onNavigate: _navigate,
      onSignOut: _auth.signOut,
    );
  }
}
