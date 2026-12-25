import 'package:material_ui/material_ui.dart';

import '../../../../core/seating/seat_layout.dart';
import '../../../../core/theme/boraq_theme.dart';
import '../../../../core/widgets/boraq_dialog.dart';
import '../../../../core/widgets/boraq_form_fields.dart';
import '../../domain/entities/bus.dart';
import '../../domain/entities/bus_draft.dart';
import 'seat_layout_editor.dart';

/// Adds a bus, or edits [bus]. Closes with true once saved.
class BusFormDialog extends StatefulWidget {
  const BusFormDialog({super.key, required this.onSubmit, this.bus});

  final Bus? bus;
  final Future<void> Function(BusDraft draft) onSubmit;

  @override
  State<BusFormDialog> createState() => _BusFormDialogState();
}

class _BusFormDialogState extends State<BusFormDialog> {
  late final _name = TextEditingController(text: widget.bus?.name);
  late final _plate = TextEditingController(text: widget.bus?.plate);
  late var _layout =
      widget.bus?.layout ??
      SeatLayout.fromTemplate(SeatTemplate.twoTwo, rows: 11);
  late var _isActive = widget.bus?.isActive ?? true;
  var _showErrors = false;
  var _isBusy = false;
  String? _failure;

  @override
  void dispose() {
    _name.dispose();
    _plate.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final draft = BusDraft(
      name: _name.text,
      plate: _plate.text,
      layout: _layout,
      isActive: _isActive,
    );
    if (!draft.isValid) {
      setState(() => _showErrors = true);
      return;
    }
    setState(() {
      _isBusy = true;
      _failure = null;
    });
    try {
      await widget.onSubmit(draft);
      if (mounted) Navigator.pop(context, true);
    } catch (error, stackTrace) {
      debugPrint('Saving bus failed: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _failure = switch (error) {
          BusRefusedException(refusal: BusRefusal.plateTaken) =>
            'توجد حافلة أخرى برقم اللوحة نفسه',
          BusRefusedException(refusal: BusRefusal.notAllowed) =>
            'لا يملك حسابك صلاحية تنفيذ هذا التغيير',
          _ => 'تعذّر حفظ الحافلة، يرجى المحاولة مجدداً',
        };
      });
    }
  }

  Widget _field(String key, String label, TextEditingController controller) =>
      BoraqLabelled(
        label: label,
        child: TextField(
          key: ValueKey(key),
          controller: controller,
          onChanged: _showErrors ? (_) => setState(() {}) : null,
          style: BoraqText.bodyMd.on(BoraqColors.onSurface),
          decoration: InputDecoration(
            errorText: _showErrors && controller.text.trim().isEmpty
                ? 'هذا الحقل مطلوب'
                : null,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final bus = widget.bus;
    final error = _showErrors && _layout.seats.isEmpty
        ? 'أضف مقعداً واحداً على الأقل'
        : _failure;
    final note = BoraqText.bodySm.on(BoraqColors.onSurfaceVariant);
    return BoraqDialog(
      title: bus == null ? 'إضافة حافلة جديدة' : 'تعديل الحافلة ${bus.plate}',
      onClose: _isBusy ? null : () => Navigator.pop(context),
      children: [
        BoraqFieldGrid(
          fields: [
            _field('bus-name', 'اسم الحافلة', _name),
            _field('bus-plate', 'رقم اللوحة', _plate),
          ],
        ),
        if (bus != null)
          Row(
            spacing: BoraqSpacing.md,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الحافلة نشطة',
                      style: BoraqText.labelLg.on(BoraqColors.onSurface),
                    ),
                    Text(
                      'لا يمكن جدولة رحلات جديدة لحافلة متوقفة. تبقى رحلاتها '
                      'المجدولة كما هي.',
                      style: note,
                    ),
                  ],
                ),
              ),
              Switch(
                key: const ValueKey('bus-active'),
                value: _isActive,
                onChanged: (value) => setState(() => _isActive = value),
              ),
            ],
          ),
        const Divider(),
        SeatLayoutEditor(
          layout: _layout,
          onChanged: (layout) => setState(() => _layout = layout),
        ),
        if (bus != null)
          Text(
            'يشمل تغيير المخطط الرحلات المجدولة التي لم تُحجز مقاعدها بعد. '
            'الرحلات التي عليها حجوزات تحتفظ بمخططها.',
            style: note,
          ),
        if (error != null)
          Text(error, style: BoraqText.bodySm.on(BoraqColors.error)),
        const Divider(),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: BoraqSpacing.sm,
          runSpacing: BoraqSpacing.sm,
          children: [
            OutlinedButton(
              onPressed: _isBusy ? null : () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              key: const ValueKey('submit-bus'),
              onPressed: _isBusy ? null : _submit,
              child: Text(bus == null ? 'حفظ وإضافة' : 'حفظ التعديلات'),
            ),
          ],
        ),
      ],
    );
  }
}
