import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

enum BoraqTone {
  success(
    BoraqColors.successContainer,
    BoraqColors.onSuccessContainer,
    BoraqColors.success,
  ),
  warning(
    BoraqColors.warningContainer,
    BoraqColors.onWarningContainer,
    BoraqColors.warning,
  ),
  error(
    BoraqColors.errorContainer,
    BoraqColors.onErrorContainer,
    BoraqColors.error,
  ),
  accent(
    BoraqColors.accentContainer,
    BoraqColors.onAccentContainer,
    BoraqColors.accent,
  ),
  info(
    BoraqColors.secondaryContainer,
    BoraqColors.onSecondaryContainer,
    BoraqColors.secondary,
  );

  const BoraqTone(this.background, this.foreground, this.dot);

  final Color background;
  final Color foreground;
  final Color dot;
}

/// Pill that names a state, optionally led by a status dot or an icon.
class BoraqBadge extends StatelessWidget {
  const BoraqBadge({
    super.key,
    required this.label,
    required this.tone,
    this.showDot = false,
    this.icon,
    this.verticalPadding = 2,
  });

  final String label;
  final BoraqTone tone;
  final bool showDot;
  final IconData? icon;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: verticalPadding),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BoraqRadius.pill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            DecoratedBox(
              decoration: BoxDecoration(
                color: tone.dot,
                shape: BoxShape.circle,
              ),
              child: const SizedBox.square(dimension: 6),
            ),
            const SizedBox(width: 6),
          ],
          if (icon != null) ...[
            // Trend arrows describe a chart, so they do not mirror in RTL.
            Icon(
              icon,
              size: 14,
              color: tone.foreground,
              textDirection: TextDirection.ltr,
            ),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BoraqText.labelMd.on(tone.foreground),
            ),
          ),
        ],
      ),
    );
  }
}
