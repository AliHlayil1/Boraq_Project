import 'package:material_ui/material_ui.dart';

import '../../../../core/formatting/amount_input_formatter.dart';
import '../../../../core/formatting/boraq_formatters.dart';
import '../../../../core/theme/boraq_theme.dart';
import '../../domain/entities/trip.dart';

/// Text being entered for one rest stop.
class RestStopInput {
  RestStopInput([RestStop? stop])
    : name = TextEditingController(text: stop?.name),
      minutes = TextEditingController(
        text: stop == null ? null : BoraqFormat.number(stop.duration.inMinutes),
      );

  final TextEditingController name;
  final TextEditingController minutes;

  RestStop get value => RestStop(
    name: name.text.trim(),
    duration: Duration(minutes: AmountInputFormatter.parse(minutes.text)),
  );

  void dispose() {
    name.dispose();
    minutes.dispose();
  }
}

/// Optional list of rest stops, each with a name and a duration.
class RestStopsField extends StatelessWidget {
  const RestStopsField({
    super.key,
    required this.stops,
    required this.showErrors,
    required this.onAdd,
    required this.onRemove,
    required this.onChanged,
  });

  final List<RestStopInput> stops;
  final bool showErrors;
  final VoidCallback onAdd;
  final ValueChanged<RestStopInput> onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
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
        for (final (index, stop) in stops.indexed)
          _RestStopRow(
            key: ObjectKey(stop),
            index: index,
            stop: stop,
            showErrors: showErrors,
            onRemove: () => onRemove(stop),
            onChanged: onChanged,
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            key: const ValueKey('add-rest-stop'),
            onPressed: onAdd,
            icon: const Icon(Icons.add, size: 16),
            label: const Text('إضافة محطة استراحة'),
          ),
        ),
      ],
    );
  }
}

class _RestStopRow extends StatelessWidget {
  const _RestStopRow({
    super.key,
    required this.index,
    required this.stop,
    required this.showErrors,
    required this.onRemove,
    required this.onChanged,
  });

  final int index;
  final RestStopInput stop;
  final bool showErrors;
  final VoidCallback onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final value = stop.value;
    final style = BoraqText.bodyMd.on(BoraqColors.onSurface);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: BoraqSpacing.sm,
      children: [
        Expanded(
          flex: 3,
          child: TextField(
            key: ValueKey('rest-stop-name-$index'),
            controller: stop.name,
            onChanged: (_) => onChanged(),
            style: style,
            decoration: InputDecoration(
              hintText: 'اسم المحطة',
              errorText: showErrors && value.name.isEmpty
                  ? 'أدخل اسم المحطة'
                  : null,
              errorMaxLines: 2,
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: TextField(
            key: ValueKey('rest-stop-minutes-$index'),
            controller: stop.minutes,
            onChanged: (_) => onChanged(),
            keyboardType: TextInputType.number,
            inputFormatters: const [AmountInputFormatter()],
            style: style,
            decoration: InputDecoration(
              hintText: 'المدة',
              suffixText: 'دقيقة',
              errorText: showErrors && value.duration <= Duration.zero
                  ? 'أدخل المدة'
                  : null,
              errorMaxLines: 2,
            ),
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
