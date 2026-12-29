import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_mobile_page.dart';

/// One of the four steps of a booking, with how far it has come.
class BookingStepPage extends StatelessWidget {
  const BookingStepPage({
    super.key,
    required this.step,
    required this.title,
    this.subtitle,
    required this.children,
    this.bottom,
  });

  static const stepCount = 4;

  /// From 1.
  final int step;
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return BoraqMobilePage(
      key: ValueKey('step-$step'),
      title: title,
      subtitle: subtitle,
      badge: Text(
        'خطوة $step من $stepCount',
        style: BoraqText.labelMd.on(BoraqColors.onSurfaceVariant),
      ),
      bottom: bottom,
      children: [
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BoraqRadius.pill,
            child: LinearProgressIndicator(
              value: step / stepCount,
              minHeight: 6,
              color: BoraqColors.primary,
              backgroundColor: BoraqColors.surfaceContainer,
            ),
          ),
        ),
        ...children,
      ],
    );
  }
}
