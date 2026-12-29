import 'package:boraq_shared/app/boraq_app.dart';
import 'package:boraq_assistant/assistant/data/assistant_repository_provider.dart';
import 'package:boraq_assistant/assistant/data/demo_assistant_repository.dart';
import 'package:boraq_assistant/assistant/domain/assigned_trip.dart';
import 'package:boraq_assistant/assistant/domain/assistant_repository.dart';
import 'package:boraq_assistant/assistant/presentation/assistant_router.dart';
import 'package:boraq_assistant/assistant/presentation/trip_screen.dart';
import 'package:boraq_assistant/assistant/presentation/widgets/ticket_scanner.dart';
import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/features/auth/data/auth_repository_provider.dart';
import 'package:flutter/widgets.dart';

import 'package:boraq_test_support/fake_auth_repository.dart';
import 'package:boraq_test_support/design_date.dart';

const assistantSession = AdminSession(
  companyName: 'شركة الشام للنقل البري',
  companyCity: 'دمشق',
  userName: 'رامي الخطيب',
  userPhone: '+963944551200',
  userEmail: 'rami@example.com',
  role: AdminRole.assistant,
);

/// Demo trips at the design's date, with failures that can be switched on.
class TestAssistantRepository extends DemoAssistantRepository {
  TestAssistantRepository() : super(clock: () => designDate);

  var isOffline = false;
  AssistantRefusal? refusal;

  void _check() {
    if (isOffline) throw StateError('offline');
    if (refusal case final refusal?) throw AssistantRefusedException(refusal);
  }

  @override
  Future<AssignedTrips> loadTrips() async {
    if (isOffline) throw StateError('offline');
    return super.loadTrips();
  }

  @override
  Future<void> startTrip(String tripId) async {
    _check();
    return super.startTrip(tripId);
  }

  @override
  Future<ScannedBooking> scanTicket(String code) async {
    _check();
    return super.scanTicket(code);
  }

  @override
  Future<void> boardPassenger(String passengerId) async {
    _check();
    return super.boardPassenger(passengerId);
  }
}

/// The assistant app on fakes. [camera] receives what reports a ticket's code.
BoraqApp assistantApp({
  FakeAuthRepository? auth,
  AssistantRepository? repository,
  void Function(ValueChanged<String> onCode)? camera,
  Future<bool> Function(String phone)? dial,
}) => BoraqApp(
  title: assistantTitle,
  router: assistantRouterProvider,
  theme: BoraqTheme.mobile,
  overrides: [
    authRepositoryProvider.overrideWithValue(
      auth ?? FakeAuthRepository(saved: assistantSession),
    ),
    assistantRepositoryProvider.overrideWithValue(
      repository ?? TestAssistantRepository(),
    ),
    ticketScannerProvider.overrideWithValue((onCode) {
      camera?.call(onCode);
      return const SizedBox.expand(key: ValueKey('camera'));
    }),
    if (dial != null) diallerProvider.overrideWithValue(dial),
  ],
);
