import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/app/boraq_app.dart';

import 'assistant/data/assistant_repository_provider.dart';
import 'assistant/data/demo_assistant_repository.dart';
import 'assistant/presentation/assistant_router.dart';
import 'assistant/presentation/widgets/ticket_scanner.dart';

import 'package:boraq_shared/core/session/admin_session.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/features/auth/data/auth_repository_provider.dart';
import 'package:boraq_shared/features/auth/data/repositories/demo_auth_repository.dart';

/// The assistant app on sample data, without a server or a camera:
/// `flutter run -t lib/main_assistant_demo.dart`.
void main() {
  runApp(
    BoraqApp(
      title: assistantTitle,
      router: assistantRouterProvider,
      theme: BoraqTheme.mobile,
      overrides: [
        authRepositoryProvider.overrideWithValue(
          DemoAuthRepository(
            account: const AdminSession(
              companyName: 'شركة الشام للنقل البري',
              companyCity: 'دمشق',
              userName: 'رامي الخطيب',
              userPhone: '+963944551200',
              userEmail: 'rami@example.com',
              role: AdminRole.assistant,
            ),
          ),
        ),
        assistantRepositoryProvider.overrideWithValue(
          DemoAssistantRepository(),
        ),
        ticketScannerProvider.overrideWithValue(
          (onCode) => _SampleTickets(onCode: onCode),
        ),
      ],
    ),
  );
}

class _SampleTickets extends StatelessWidget {
  const _SampleTickets({required this.onCode});

  final ValueChanged<String> onCode;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: BoraqSpacing.sm,
        children: [
          for (final (label, code) in const [
            ('تذكرة لراكبين', DemoAssistantRepository.ticket),
            ('تذكرة صعد راكبها', DemoAssistantRepository.singleTicket),
            ('تذكرة رحلة أخرى', DemoAssistantRepository.otherTripTicket),
            ('تذكرة غير صالحة', 'unknown'),
          ])
            OutlinedButton(onPressed: () => onCode(code), child: Text(label)),
        ],
      ),
    );
  }
}
