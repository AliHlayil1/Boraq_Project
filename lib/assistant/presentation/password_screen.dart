import 'package:material_ui/material_ui.dart';

import '../../core/theme/boraq_theme.dart';
import '../../core/widgets/boraq_card.dart';
import '../../core/widgets/boraq_mobile_page.dart';
import '../../features/auth/presentation/password_form.dart';

class PasswordScreen extends StatelessWidget {
  const PasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const BoraqMobilePage(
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
