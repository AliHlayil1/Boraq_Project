import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// Lays cards out in equal columns, stretching each row to its tallest card.
class BoraqCardGrid extends StatelessWidget {
  const BoraqCardGrid({
    super.key,
    required this.columnsFor,
    required this.children,
  });

  /// Number of columns for the available width.
  final int Function(double width) columnsFor;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = columnsFor(constraints.maxWidth);
        return Column(
          spacing: BoraqSpacing.md,
          children: [
            for (var start = 0; start < children.length; start += columns)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: BoraqSpacing.md,
                  children: [
                    for (var index = start; index < start + columns; index++)
                      Expanded(
                        child: index < children.length
                            ? children[index]
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
