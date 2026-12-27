import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// Filters the open screen while typing.
class BoraqSearchField extends StatelessWidget {
  const BoraqSearchField({
    super.key,
    this.hintText = 'ابحث هنا...',
    required this.onChanged,
  });

  final String hintText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: BoraqText.bodyMd.on(BoraqColors.onSurface),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: BoraqText.bodyMd.on(BoraqColors.onSurfaceVariant),
        prefixIcon: const Icon(
          Icons.search,
          size: 18,
          color: BoraqColors.onSurfaceVariant,
        ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 38,
          minHeight: 38,
        ),
      ),
    );
  }
}
