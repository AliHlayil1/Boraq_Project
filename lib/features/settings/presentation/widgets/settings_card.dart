import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/boraq_theme.dart';
import '../../../../core/widgets/boraq_card.dart';

class SettingsCard extends StatelessWidget {
  const SettingsCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return BoraqCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.md,
        children: [
          BoraqSectionTitle(title: title, subtitle: subtitle),
          const Divider(),
          ...children,
        ],
      ),
    );
  }
}
