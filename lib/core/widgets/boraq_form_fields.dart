import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// Form fields side by side, or stacked when space is tight.
class BoraqFieldGrid extends StatelessWidget {
  const BoraqFieldGrid({super.key, required this.fields});

  final List<Widget> fields;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 440 ? 2 : 1;
        return Column(
          spacing: BoraqSpacing.md,
          children: [
            for (var start = 0; start < fields.length; start += columns)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: BoraqSpacing.md,
                children: [
                  for (final field in fields.skip(start).take(columns))
                    Expanded(child: field),
                ],
              ),
          ],
        );
      },
    );
  }
}

/// A form control under its label.
class BoraqLabelled extends StatelessWidget {
  const BoraqLabelled({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.xs,
      children: [
        Text(label, style: BoraqText.labelMd.on(BoraqColors.onSurface)),
        child,
      ],
    );
  }
}
