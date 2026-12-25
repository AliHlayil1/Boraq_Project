import 'package:material_ui/material_ui.dart';

import '../core/navigation/admin_destination.dart';
import '../core/theme/boraq_theme.dart';
import '../features/dashboard/data/repositories/demo_dashboard_repository.dart';
import '../features/dashboard/domain/repositories/dashboard_repository.dart';
import '../features/dashboard/domain/use_cases/load_dashboard.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/trips/data/repositories/demo_trips_repository.dart';
import '../features/trips/domain/repositories/trips_repository.dart';
import '../features/trips/presentation/trips_screen.dart';
import 'demo_admin_session.dart';

/// Composition root: chooses the implementations the screens depend on.
class BoraqApp extends StatefulWidget {
  const BoraqApp({super.key, this.dashboardRepository, this.tripsRepository});

  /// Defaults to the demo data source.
  final DashboardRepository? dashboardRepository;

  /// Defaults to the demo data source.
  final TripsRepository? tripsRepository;

  @override
  State<BoraqApp> createState() => _BoraqAppState();
}

class _BoraqAppState extends State<BoraqApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final _loadDashboard = LoadDashboard(
    widget.dashboardRepository ?? DemoDashboardRepository(),
  );

  // Kept here so that trips survive moving between screens.
  late final _tripsRepository = widget.tripsRepository ?? DemoTripsRepository();
  var _destination = AdminDestination.dashboard;

  void _navigate(AdminDestination destination) {
    switch (destination) {
      case AdminDestination.dashboard || AdminDestination.trips:
        setState(() => _destination = destination);
      default:
        _announce('شاشة «${destination.label}» قيد التطوير وستتوفر قريباً.');
    }
  }

  void _signOut() => _announce('سيتوفر تسجيل الخروج عند ربط نظام الحسابات.');

  void _announce(String message) {
    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'بُراق | إدارة النقل بين المحافظات',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: BoraqTheme.light,
      home: _destination == AdminDestination.trips
          ? TripsScreen(
              session: demoAdminSession,
              repository: _tripsRepository,
              onNavigate: _navigate,
              onSignOut: _signOut,
            )
          : DashboardScreen(
              session: demoAdminSession,
              loadDashboard: _loadDashboard,
              onNavigate: _navigate,
              onSignOut: _signOut,
            ),
    );
  }
}
