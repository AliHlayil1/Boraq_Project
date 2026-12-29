import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';
import 'package:boraq_shared/features/auth/presentation/password_form.dart';

class CustomerPasswordScreen extends StatelessWidget {
  const CustomerPasswordScreen({super.key});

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
