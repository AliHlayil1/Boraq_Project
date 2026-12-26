import 'package:material_ui/material_ui.dart';

import '../../core/theme/boraq_theme.dart';
import '../../core/widgets/boraq_card.dart';
import '../../features/auth/presentation/password_form.dart';
import 'widgets/assistant_page.dart';

class PasswordScreen extends StatelessWidget {
  const PasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AssistantPage(
      title: 'تغيير كلمة المرور',
      children: [
        BoraqCard(
          padding: EdgeInsets.all(BoraqSpacing.md),
          child: PasswordForm(),
        ),
      ],
    );
  }
}
