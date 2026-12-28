import 'package:material_ui/material_ui.dart';

import '../formatting/boraq_formatters.dart';
import '../theme/boraq_theme.dart';
import '../widgets/boraq_form_fields.dart';
import 'boraq_form_field.dart';

/// Date and time side by side, each opening its own picker.
class BoraqDateTimeField extends BoraqFormField<DateTime, DateTime> {
  BoraqDateTimeField({
    super.key,
    required super.formControlName,
    super.formErrors,
    required String label,
    required DateTime firstDate,
    required DateTime lastDate,
  }) : super(
         builder: (field) => _DateTimeBoxes(
           label: label,
           value: field.value!,
           firstDate: firstDate,
           lastDate: lastDate,
           error: field.errorText,
           onChanged: field.didChange,
         ),
       );
}

class _DateTimeBoxes extends StatelessWidget {
  const _DateTimeBoxes({
    required this.label,
    required this.value,
    required this.firstDate,
    required this.lastDate,
    required this.onChanged,
    required this.error,
  });

  final String label;
  final DateTime value;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime> onChanged;
  final String? error;

  Future<void> _pickDate(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: value,
      firstDate: value.isBefore(firstDate) ? value : firstDate,
      lastDate: lastDate,
    );
    if (date == null || !context.mounted) return;
    onChanged(
      DateTime(date.year, date.month, date.day, value.hour, value.minute),
    );
  }

  Future<void> _pickTime(BuildContext context) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(value),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (time == null || !context.mounted) return;
    onChanged(
      DateTime(value.year, value.month, value.day, time.hour, time.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BoraqLabelled(
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.xs,
        children: [
          Row(
            spacing: BoraqSpacing.sm,
            children: [
              Expanded(
                flex: 3,
                child: _PickerBox(
                  semanticLabel: '$label، التاريخ',
                  text: BoraqFormat.date(value),
                  hasError: error != null,
                  onTap: () => _pickDate(context),
                ),
              ),
              Expanded(
                flex: 2,
                child: _PickerBox(
                  semanticLabel: '$label، الوقت',
                  text: BoraqFormat.time(value),
                  hasError: error != null,
                  onTap: () => _pickTime(context),
                ),
              ),
            ],
          ),
          if (error case final error?)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12),
              child: Text(error, style: BoraqText.bodySm.on(BoraqColors.error)),
            ),
        ],
      ),
    );
  }
}

class _PickerBox extends StatelessWidget {
  const _PickerBox({
    required this.semanticLabel,
    required this.text,
    required this.hasError,
    required this.onTap,
  });

  final String semanticLabel;
  final String text;
  final bool hasError;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      button: true,
      child: Material(
        color: BoraqColors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BoraqRadius.control,
          side: BorderSide(
            color: hasError ? BoraqColors.error : BoraqColors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Text(
              text,
              maxLines: 1,
              style: BoraqText.bodyMd.on(BoraqColors.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}
