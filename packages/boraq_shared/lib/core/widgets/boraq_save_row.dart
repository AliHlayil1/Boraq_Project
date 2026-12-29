import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// The save button of a form on a page, under why the last attempt failed.
class BoraqSaveRow extends StatelessWidget {
  const BoraqSaveRow({
    super.key,
    required this.buttonKey,
    required this.label,
    required this.failure,
    required this.onPressed,
  });

  final Key buttonKey;
  final String label;
  final String? failure;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BoraqSpacing.sm,
      children: [
        if (failure case final failure?)
          Text(failure, style: BoraqText.bodySm.on(BoraqColors.error)),
        FilledButton(key: buttonKey, onPressed: onPressed, child: Text(label)),
      ],
    );
  }
}
