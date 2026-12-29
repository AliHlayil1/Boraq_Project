import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/forms/boraq_text_field.dart';
import 'package:boraq_shared/core/seating/seat_layout.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_card.dart';
import 'package:boraq_shared/core/widgets/boraq_seat_map.dart';

enum _Tool { places, numbers }

/// Designs a layout from a template, by size, or one place at a time.
class SeatLayoutEditor extends StatefulWidget {
  const SeatLayoutEditor({
    super.key,
    required this.layout,
    required this.onChanged,
  });

  final SeatLayout layout;
  final ValueChanged<SeatLayout> onChanged;

  @override
  State<SeatLayoutEditor> createState() => _SeatLayoutEditorState();
}

class _SeatLayoutEditorState extends State<SeatLayoutEditor> {
  var _tool = _Tool.places;

  Future<void> _onTap(int row, int column) async {
    final layout = widget.layout;
    if (_tool == _Tool.places) {
      widget.onChanged(layout.toggled(row, column));
      return;
    }
    final seat = layout.seatAt(row, column);
    if (seat == null) return;
    final number = await showDialog<String>(
      context: context,
      builder: (_) => _SeatNumberDialog(layout: layout, seat: seat),
    );
    if (number != null && mounted) {
      widget.onChanged(layout.withNumber(seat, number));
    }
  }

  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    final count = layout.seats.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        BoraqSectionTitle(
          title: 'مخطط المقاعد',
          subtitle: count == 0
              ? 'لا توجد مقاعد'
              : 'السعة: ${BoraqFormat.seats(count)}',
        ),
        Wrap(
          spacing: BoraqSpacing.sm,
          runSpacing: BoraqSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'ابدأ من نموذج:',
              style: BoraqText.labelMd.on(BoraqColors.onSurface),
            ),
            for (final template in SeatTemplate.values)
              OutlinedButton(
                key: ValueKey('template-${template.name}'),
                onPressed: () => widget.onChanged(
                  SeatLayout.fromTemplate(template, rows: layout.rows),
                ),
                child: Text(BoraqFormat.ltr(template.label)),
              ),
          ],
        ),
        Wrap(
          spacing: BoraqSpacing.lg,
          runSpacing: BoraqSpacing.sm,
          children: [
            _Stepper(
              name: 'rows',
              label: 'الصفوف',
              value: layout.rows,
              max: SeatLayout.maxRows,
              onChanged: (rows) => widget.onChanged(layout.resized(rows: rows)),
            ),
            _Stepper(
              name: 'columns',
              label: 'الأعمدة مع الممر',
              value: layout.columns,
              max: SeatLayout.maxColumns,
              onChanged: (columns) =>
                  widget.onChanged(layout.resized(columns: columns)),
            ),
          ],
        ),
        Wrap(
          spacing: BoraqSpacing.sm,
          runSpacing: BoraqSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final (tool, label) in const [
              (_Tool.places, 'إضافة وإزالة'),
              (_Tool.numbers, 'تعديل الأرقام'),
            ])
              ChoiceChip(
                key: ValueKey('seat-tool-${tool.name}'),
                label: Text(label),
                labelStyle: BoraqText.labelMd.on(BoraqColors.onSurface),
                selectedColor: BoraqColors.secondaryContainer,
                checkmarkColor: BoraqColors.onSurface,
                backgroundColor: BoraqColors.surface,
                side: const BorderSide(color: BoraqColors.outlineVariant),
                selected: _tool == tool,
                onSelected: (_) => setState(() => _tool = tool),
              ),
            TextButton(
              key: const ValueKey('renumber-seats'),
              onPressed: () => widget.onChanged(layout.renumbered()),
              child: const Text('ترقيم تلقائي'),
            ),
          ],
        ),
        Text(
          _tool == _Tool.places
              ? 'اضغط على مقعد لإزالته، أو على مكان فارغ لإضافة مقعد.'
              : 'اضغط على مقعد لتغيير رقمه ليطابق الرقم المكتوب في الحافلة.',
          style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
        ),
        BoraqSeatMap(layout: layout, onTap: _onTap),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.name,
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final String name;
  final String label;
  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: BoraqText.labelMd.on(BoraqColors.onSurface)),
        IconButton(
          key: ValueKey('fewer-$name'),
          tooltip: 'إنقاص $label',
          onPressed: value > 1 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove, size: 18),
        ),
        Text('$value', style: BoraqText.labelLg.on(BoraqColors.onSurface)),
        IconButton(
          key: ValueKey('more-$name'),
          tooltip: 'زيادة $label',
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add, size: 18),
        ),
      ],
    );
  }
}

/// Closes with the seat's new number, or null when dismissed.
class _SeatNumberDialog extends StatefulWidget {
  const _SeatNumberDialog({required this.layout, required this.seat});

  final SeatLayout layout;
  final Seat seat;

  @override
  State<_SeatNumberDialog> createState() => _SeatNumberDialogState();
}

class _SeatNumberDialogState extends State<_SeatNumberDialog> {
  static const _taken = 'taken';

  late final _form = FormGroup({
    'number': FormControl<String>(
      value: widget.seat.number,
      validators: [Validators.required, Validators.delegate(_checkUnused)],
    ),
  });

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Map<String, dynamic>? _checkUnused(AbstractControl<dynamic> control) {
    final number = (control.value as String? ?? '').trim();
    final isTaken =
        number != widget.seat.number && widget.layout.hasNumber(number);
    return isTaken ? {_taken: true} : null;
  }

  void _submit() {
    if (_form.invalid) {
      _form.markAllAsTouched();
      return;
    }
    Navigator.pop(context, (_form.control('number').value as String).trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: BoraqColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BoraqRadius.card),
      title: const Text('رقم المقعد'),
      content: ReactiveForm(
        formGroup: _form,
        child: BoraqTextField<String>(
          key: const ValueKey('seat-number'),
          formControlName: 'number',
          autofocus: true,
          maxLength: 4,
          onSubmitted: _submit,
          validationMessages: {
            ValidationMessage.required: (_) => 'أدخل رقم المقعد',
            _taken: (_) => 'هذا الرقم مستخدم لمقعد آخر',
          },
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('تراجع'),
        ),
        FilledButton(
          key: const ValueKey('submit-seat-number'),
          onPressed: _submit,
          child: const Text('حفظ الرقم'),
        ),
      ],
    );
  }
}
