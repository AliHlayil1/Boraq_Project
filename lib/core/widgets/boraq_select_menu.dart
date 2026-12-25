import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// Compact button that opens a menu of options and shows the selected one.
class BoraqSelectMenu<T> extends StatelessWidget {
  const BoraqSelectMenu({
    super.key,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
  });

  final List<T> options;
  final T selected;
  final String Function(T option) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      menuChildren: [
        for (final option in options)
          MenuItemButton(
            onPressed: () => onChanged(option),
            trailingIcon: option == selected
                ? const Icon(Icons.check, size: 16)
                : null,
            child: Text(labelOf(option)),
          ),
      ],
      builder: (context, controller, _) => OutlinedButton(
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        style: OutlinedButton.styleFrom(
          backgroundColor: BoraqColors.surfaceContainerLow,
          foregroundColor: BoraqColors.onSurface,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: BoraqSpacing.sm,
          children: [
            Text(labelOf(selected)),
            const Icon(
              Icons.expand_more,
              size: 16,
              color: BoraqColors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
