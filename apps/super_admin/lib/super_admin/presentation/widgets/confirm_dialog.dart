import 'package:material_ui/material_ui.dart';

import 'package:boraq_shared/core/forms/form_submission.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_dialog.dart';
import 'package:boraq_shared/core/widgets/boraq_form_actions.dart';

import 'company_labels.dart';

/// Explains a change before [onConfirm] makes it. Closes with true once done.
class ConfirmDialog extends StatefulWidget {
  const ConfirmDialog({
    super.key,
    required this.title,
    required this.points,
    required this.confirmLabel,
    this.isDestructive = false,
    required this.onConfirm,
  });

  final String title;

  /// What will happen, one line each.
  final List<String> points;
  final String confirmLabel;
  final bool isDestructive;
  final Future<void> Function() onConfirm;

  @override
  State<ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<ConfirmDialog>
    with FormSubmission<ConfirmDialog> {
  @override
  String describeFailure(Object error) => describePlatformFailure(error);

  Future<void> _submit() async {
    final isDone = await submit(widget.onConfirm);
    if (isDone && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return BoraqDialog(
      title: widget.title,
      onClose: isBusy ? null : () => Navigator.pop(context),
      children: [
        for (final point in widget.points)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: BoraqSpacing.sm,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 3),
                child: Icon(
                  Icons.info_outline,
                  size: 16,
                  color: BoraqColors.onSurfaceVariant,
                ),
              ),
              Expanded(
                child: Text(
                  point,
                  style: BoraqText.bodyMd.on(BoraqColors.onSurface),
                ),
              ),
            ],
          ),
        BoraqFormActions(
          submitKey: const ValueKey('confirm'),
          submitLabel: widget.confirmLabel,
          isBusy: isBusy,
          failure: failure,
          isDestructive: widget.isDestructive,
          onSubmit: _submit,
        ),
      ],
    );
  }
}
