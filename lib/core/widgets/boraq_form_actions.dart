import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';

/// The end of a form dialog: why saving failed, then cancel and submit.
class BoraqFormActions extends StatelessWidget {
  const BoraqFormActions({
    super.key,
    required this.submitKey,
    required this.submitLabel,
    required this.isBusy,
    required this.failure,
    required this.onSubmit,
    this.isDestructive = false,
  });

  final Key submitKey;
  final String submitLabel;
  final bool isBusy;
  final String? failure;

  /// Null while there is nothing to submit.
  final VoidCallback? onSubmit;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.md,
      children: [
        if (failure case final failure?)
          Text(failure, style: BoraqText.bodySm.on(BoraqColors.error)),
        const Divider(),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: BoraqSpacing.sm,
          runSpacing: BoraqSpacing.sm,
          children: [
            OutlinedButton(
              onPressed: isBusy ? null : () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              key: submitKey,
              onPressed: isBusy ? null : onSubmit,
              style: isDestructive
                  ? FilledButton.styleFrom(backgroundColor: BoraqColors.error)
                  : null,
              child: Text(submitLabel),
            ),
          ],
        ),
      ],
    );
  }
}
