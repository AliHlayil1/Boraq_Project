import 'package:material_ui/material_ui.dart';

import '../theme/boraq_theme.dart';
import 'boraq_form_field.dart';

/// A labelled switch bound to a control, with a [note] on what it does.
class BoraqSwitchField extends StatelessWidget {
  const BoraqSwitchField({
    super.key,
    required this.formControlName,
    required this.label,
    required this.note,
  });

  final String formControlName;
  final String label;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: BoraqSpacing.md,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: BoraqText.labelLg.on(BoraqColors.onSurface)),
              Text(
                note,
                style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        BoraqFormField<bool, bool>(
          formControlName: formControlName,
          builder: (field) =>
              Switch(value: field.value!, onChanged: field.didChange),
        ),
      ],
    );
  }
}
