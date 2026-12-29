import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/forms/boraq_text_field.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';

import '../trip_form.dart';

/// Optional list of rest stops, each with a name and a duration.
class RestStopsField extends StatelessWidget {
  const RestStopsField({super.key, required this.form});

  final TripForm form;

  @override
  Widget build(BuildContext context) {
    return ReactiveFormArray<Map<String, Object?>>(
      formArray: form.stops,
      builder: (context, stops, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: BoraqSpacing.sm,
        children: [
          Text(
            'محطات الاستراحة (اختياري)',
            style: BoraqText.labelMd.on(BoraqColors.onSurface),
          ),
          Text(
            'للاستراحة فقط، دون صعود المسافرين أو نزولهم.',
            style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
          ),
          for (final (index, stop) in stops.controls.indexed)
            ReactiveForm(
              key: ObjectKey(stop),
              formGroup: stop as FormGroup,
              child: _RestStopRow(
                index: index,
                onRemove: () => form.removeStop(index),
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              key: const ValueKey('add-rest-stop'),
              onPressed: form.addStop,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('إضافة محطة استراحة'),
            ),
          ),
        ],
      ),
    );
  }
}

class _RestStopRow extends StatelessWidget {
  const _RestStopRow({required this.index, required this.onRemove});

  final int index;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    String minutesMessage(Object _) => 'أدخل المدة';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BoraqSpacing.sm,
      children: [
        Expanded(
          flex: 3,
          child: BoraqTextField<String>(
            key: ValueKey('rest-stop-name-$index'),
            formControlName: TripForm.stopName,
            hintText: 'اسم المحطة',
            validationMessages: {
              ValidationMessage.required: (_) => 'أدخل اسم المحطة',
            },
          ),
        ),
        Expanded(
          flex: 2,
          child: BoraqTextField<int>(
            key: ValueKey('rest-stop-minutes-$index'),
            formControlName: TripForm.stopMinutes,
            hintText: 'المدة',
            suffixText: 'دقيقة',
            validationMessages: {
              ValidationMessage.required: minutesMessage,
              ValidationMessage.min: minutesMessage,
            },
          ),
        ),
        IconButton(
          key: ValueKey('remove-rest-stop-$index'),
          tooltip: 'حذف محطة الاستراحة',
          onPressed: onRemove,
          icon: const Icon(Icons.delete_outline, size: 20),
          color: BoraqColors.onSurfaceVariant,
        ),
      ],
    );
  }
}
