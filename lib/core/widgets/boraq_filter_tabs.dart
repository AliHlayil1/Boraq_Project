import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// Segmented filter with an "all" tab, represented by null, before [values].
class BoraqFilterTabs<T extends Enum> extends StatelessWidget {
  const BoraqFilterTabs({
    super.key,
    required this.keyPrefix,
    required this.values,
    required this.labelOf,
    required this.selected,
    required this.onChanged,
  });

  /// Tabs are keyed `<keyPrefix>-<value name>`, or `<keyPrefix>-all`.
  final String keyPrefix;
  final List<T> values;
  final String Function(T value) labelOf;
  final T? selected;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: BoraqColors.surfaceContainerLow,
        borderRadius: BoraqRadius.control,
        border: Border.all(color: BoraqColors.outlineVariant),
      ),
      // Scrolls when the tabs are wider than a phone screen.
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final value in [null, ...values])
              _Tab(
                key: ValueKey('$keyPrefix-${value?.name ?? 'all'}'),
                label: value == null ? 'الكل' : labelOf(value),
                isSelected: value == selected,
                onTap: () => onChanged(value),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(6));
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? BoraqColors.surface : Colors.transparent,
        elevation: isSelected ? 1 : 0,
        shadowColor: const Color(0x33172B4D),
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            child: Text(
              label,
              maxLines: 1,
              style: BoraqText.labelMd.on(
                isSelected ? BoraqColors.primary : BoraqColors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
