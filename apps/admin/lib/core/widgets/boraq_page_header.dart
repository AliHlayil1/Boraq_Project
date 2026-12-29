import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';
import 'boraq_badge.dart';
import 'boraq_card.dart';

/// Card that opens a screen: heading, supporting line and primary actions.
class BoraqPageHeader extends StatelessWidget {
  const BoraqPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.isDemo,
    required this.actions,
  });

  final String title;
  final String subtitle;

  /// Whether to mark the screen's values as sample data.
  final bool isDemo;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return BoraqCard(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: BoraqSpacing.md,
        runSpacing: BoraqSpacing.md,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: BoraqSpacing.xs,
            children: [
              Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    title,
                    style: BoraqText.headlineLg.on(BoraqColors.onSurface),
                  ),
                  if (isDemo)
                    const BoraqBadge(
                      label: 'بيانات تجريبية',
                      tone: BoraqTone.info,
                    ),
                ],
              ),
              Text(
                subtitle,
                style: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
              ),
            ],
          ),
          Wrap(
            spacing: BoraqSpacing.sm,
            runSpacing: BoraqSpacing.sm,
            children: actions,
          ),
        ],
      ),
    );
  }
}
