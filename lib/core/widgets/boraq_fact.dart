import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// A small caption above its value.
class BoraqFact extends StatelessWidget {
  const BoraqFact({
    super.key,
    required this.label,
    required this.value,
    required this.style,
  });

  final String label;
  final String value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
        ),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
      ],
    );
  }
}
