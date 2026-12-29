import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/theme/boraq_theme.dart';

/// What the colours of the seat map mean.
class SeatLegend extends StatelessWidget {
  const SeatLegend({super.key, this.showsPicked = true});

  final bool showsPicked;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: BoraqSpacing.lg,
      runSpacing: BoraqSpacing.sm,
      alignment: WrapAlignment.center,
      children: [
        for (final (label, fill, border) in [
          ('متاح', BoraqColors.secondaryContainer, BoraqColors.secondary),
          if (showsPicked) ('مختار', BoraqColors.primary, BoraqColors.primary),
          ('محجوز', BoraqColors.surfaceContainer, BoraqColors.outlineVariant),
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: fill,
                  border: Border.all(color: border),
                  borderRadius: const BorderRadius.all(Radius.circular(5)),
                ),
              ),
              Text(label, style: BoraqText.labelMd.on(BoraqColors.onSurface)),
            ],
          ),
      ],
    );
  }
}
