import 'package:material_ui/material_ui.dart';

import '../../../../core/formatting/amount_input_formatter.dart';
import '../../../../core/formatting/boraq_formatters.dart';
import '../../../../core/theme/boraq_theme.dart';
import '../../domain/entities/trip.dart';
import '../../domain/entities/trip_draft.dart';
import '../../domain/entities/trips_overview.dart';
import 'rest_stops_field.dart';

/// How far ahead trips can be scheduled and browsed.
const tripPlanningHorizon = Duration(days: 365);

String _refusalMessage(TripRefusal refusal) => switch (refusal) {
  TripRefusal.notAllowed => 'لا يملك حسابك صلاحية تنفيذ هذا التغيير',
  TripRefusal.busUnavailable => 'الحافلة المختارة لم تعد متاحة',
  TripRefusal.driverUnavailable => 'السائق المختار لم يعد متاحاً',
  TripRefusal.assistantUnavailable => 'المعاون المختار لم يعد متاحاً',
  TripRefusal.departureInPast => 'اختر موعداً لم يمضِ بعد',
  TripRefusal.tripNotScheduled =>
    'انطلقت الرحلة أو أُلغيت، فلم يعد تعديلها ممكناً',
  TripRefusal.tripHasBookings => 'لا يمكن تغيير المدن بعد حجز المقاعد',
};

/// Schedules a trip, or edits [trip]. Closes with a message to announce, or
/// null when dismissed.
class TripFormDialog extends StatefulWidget {
  const TripFormDialog({
    super.key,
    required this.overview,
    required this.day,
    required this.onSubmit,
    this.trip,
    this.onCancelTrip,
  });

  final TripsOverview overview;

  /// The day a new trip is proposed for.
  final DateTime day;
  final Trip? trip;

  /// Saves the draft and returns the message to announce.
  final Future<String> Function(TripDraft draft) onSubmit;

  /// Cancels [trip] and returns the message to announce.
  final Future<String> Function()? onCancelTrip;

  @override
  State<TripFormDialog> createState() => _TripFormDialogState();
}

class _TripFormDialogState extends State<TripFormDialog> {
  static const _required = 'هذا الحقل مطلوب';

  late final _price = TextEditingController();
  late String _origin;
  late String _destination;
  late DateTime _departureAt;
  late DateTime _arrivalAt;
  TripBus? _bus;
  TripStaff? _driver;
  TripStaff? _assistant;
  final _restStops = <RestStopInput>[];

  /// Errors appear once the administrator has tried to save.
  var _showErrors = false;
  var _isBusy = false;
  String? _failure;

  bool get _isEditing => widget.trip != null;
  bool get _areCitiesLocked => widget.trip?.hasBookings ?? false;

  @override
  void initState() {
    super.initState();
    final trip = widget.trip;
    if (trip != null) {
      _origin = trip.origin;
      _destination = trip.destination;
      _departureAt = trip.departureAt;
      _arrivalAt = trip.arrivalAt;
      _bus = trip.bus;
      _driver = trip.driver;
      _assistant = trip.assistant;
      _price.text = BoraqFormat.number(trip.priceSyp);
      _restStops.addAll(trip.restStops.map(RestStopInput.new));
      return;
    }
    final cities = widget.overview.cities;
    _origin = cities[0];
    _destination = cities[1];
    _departureAt = _proposedDeparture();
    _arrivalAt = _departureAt.add(const Duration(hours: 2));
  }

  @override
  void dispose() {
    _price.dispose();
    for (final stop in _restStops) {
      stop.dispose();
    }
    super.dispose();
  }

  /// 18:30 on the shown day, or on the next one if that has passed.
  DateTime _proposedDeparture() {
    final now = widget.overview.generatedAt;
    final day = widget.day.isBefore(now) ? now : widget.day;
    final departure = DateTime(day.year, day.month, day.day, 18, 30);
    return departure.isAfter(now)
        ? departure
        : DateTime(day.year, day.month, day.day + 1, 18, 30);
  }

  /// A departure may stay in the past only if it was already saved so.
  bool get _departureHasPassed =>
      !_departureAt.isAfter(widget.overview.generatedAt) &&
      _departureAt != widget.trip?.departureAt;

  void _setDeparture(DateTime value) {
    final travelTime = _arrivalAt.difference(_departureAt);
    setState(() {
      _departureAt = value;
      _arrivalAt = value.add(travelTime);
    });
  }

  Future<void> _submit() async {
    final bus = _bus;
    final driver = _driver;
    final assistant = _assistant;
    if (_issues.isNotEmpty ||
        _departureHasPassed ||
        bus == null ||
        driver == null ||
        assistant == null) {
      setState(() => _showErrors = true);
      return;
    }
    await _run(
      () => widget.onSubmit(
        TripDraft(
          origin: _origin,
          destination: _destination,
          departureAt: _departureAt,
          arrivalAt: _arrivalAt,
          bus: bus,
          driver: driver,
          assistant: assistant,
          priceSyp: AmountInputFormatter.parse(_price.text),
          restStops: _restStopValues,
        ),
      ),
    );
  }

  Future<void> _confirmCancellation() async {
    final isConfirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: BoraqColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: BoraqRadius.card),
        title: const Text('إلغاء الرحلة؟'),
        content: Text(
          'ستُلغى الرحلة ${BoraqFormat.ltr(widget.trip!.reference)} '
          'ولا يمكن التراجع عن ذلك.',
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('تراجع'),
          ),
          FilledButton(
            key: const ValueKey('confirm-cancel-trip'),
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: BoraqColors.error),
            child: const Text('نعم، إلغاء الرحلة'),
          ),
        ],
      ),
    );
    if (isConfirmed ?? false) await _run(widget.onCancelTrip!);
  }

  /// Runs [action], then closes; on failure keeps the form and its values.
  Future<void> _run(Future<String> Function() action) async {
    setState(() {
      _isBusy = true;
      _failure = null;
    });
    try {
      final message = await action();
      if (mounted) Navigator.pop(context, message);
    } catch (error, stackTrace) {
      debugPrint('Saving trip failed: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _failure = error is TripRefusedException
            ? _refusalMessage(error.refusal)
            : 'تعذّر حفظ التغييرات، يرجى المحاولة مجدداً';
      });
    }
  }

  List<RestStop> get _restStopValues => [
    for (final stop in _restStops) stop.value,
  ];

  void _addRestStop() => setState(() => _restStops.add(RestStopInput()));

  void _removeRestStop(RestStopInput stop) {
    setState(() => _restStops.remove(stop));
    // Its fields still use the controllers until the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => stop.dispose());
  }

  Set<TripDraftIssue> get _issues => TripDraft.check(
    origin: _origin,
    destination: _destination,
    departureAt: _departureAt,
    arrivalAt: _arrivalAt,
    priceSyp: AmountInputFormatter.parse(_price.text),
    restStops: _restStopValues,
  );

  @override
  Widget build(BuildContext context) {
    final overview = widget.overview;
    final issues = _showErrors ? _issues : const <TripDraftIssue>{};
    String? errorFor(TripDraftIssue issue, String message) =>
        issues.contains(issue) ? message : null;
    String? errorIfMissing(Object? value) =>
        _showErrors && value == null ? _required : null;

    final fields = [
      _Dropdown<String>(
        key: const ValueKey('trip-origin'),
        label: 'مدينة الانطلاق',
        value: _origin,
        options: overview.cities,
        labelOf: (city) => city,
        onChanged: _areCitiesLocked
            ? null
            : (city) => setState(() => _origin = city),
      ),
      _Dropdown<String>(
        key: const ValueKey('trip-destination'),
        label: 'مدينة الوصول',
        value: _destination,
        options: overview.cities,
        labelOf: (city) => city,
        error: errorFor(
          TripDraftIssue.sameCities,
          'اختر مدينة مختلفة عن مدينة الانطلاق',
        ),
        onChanged: _areCitiesLocked
            ? null
            : (city) => setState(() => _destination = city),
      ),
      _DateTimeField(
        label: 'موعد الانطلاق (24 ساعة)',
        value: _departureAt,
        firstDate: overview.generatedAt,
        error: _showErrors && _departureHasPassed
            ? 'اختر موعداً لم يمضِ بعد'
            : null,
        onChanged: _setDeparture,
      ),
      _DateTimeField(
        label: 'موعد الوصول المتوقع',
        value: _arrivalAt,
        firstDate: overview.generatedAt,
        error: errorFor(
          TripDraftIssue.arrivalNotAfterDeparture,
          'يجب أن يكون الوصول بعد الانطلاق',
        ),
        onChanged: (value) => setState(() => _arrivalAt = value),
      ),
      _Dropdown<TripBus>(
        key: const ValueKey('trip-bus'),
        label: 'الحافلة',
        value: _bus,
        options: overview.buses,
        labelOf: (bus) => '${bus.plate} • ${bus.name}',
        error: errorIfMissing(_bus),
        onChanged: _isEditing ? null : (bus) => setState(() => _bus = bus),
      ),
      _Dropdown<TripStaff>(
        key: const ValueKey('trip-driver'),
        label: 'السائق',
        value: _driver,
        options: overview.drivers,
        labelOf: (driver) => driver.name,
        error: errorIfMissing(_driver),
        onChanged: _isEditing
            ? null
            : (driver) => setState(() => _driver = driver),
      ),
      _Dropdown<TripStaff>(
        key: const ValueKey('trip-assistant'),
        label: 'المعاون',
        value: _assistant,
        options: overview.assistants,
        labelOf: (assistant) => assistant.name,
        error: errorIfMissing(_assistant),
        onChanged: (assistant) => setState(() => _assistant = assistant),
      ),
      _Labelled(
        label: 'سعر التذكرة (ل.س)',
        child: TextField(
          key: const ValueKey('trip-price'),
          controller: _price,
          keyboardType: TextInputType.number,
          inputFormatters: const [AmountInputFormatter()],
          onChanged: (_) => setState(() {}),
          style: BoraqText.bodyMd.on(BoraqColors.onSurface),
          decoration: InputDecoration(
            suffixText: 'ل.س',
            errorText: errorFor(
              TripDraftIssue.priceNotPositive,
              'أدخل سعراً أكبر من صفر',
            ),
          ),
        ),
      ),
    ];

    return Dialog(
      backgroundColor: BoraqColors.surface,
      insetPadding: const EdgeInsets.all(BoraqSpacing.md),
      shape: const RoundedRectangleBorder(
        borderRadius: BoraqRadius.card,
        side: BorderSide(color: BoraqColors.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(BoraqSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: BoraqSpacing.md,
            children: [
              _Title(
                text: _isEditing
                    ? 'تعديل الرحلة ${BoraqFormat.ltr(widget.trip!.reference)}'
                    : 'جدولة رحلة جديدة',
                onClose: _isBusy ? null : () => Navigator.pop(context),
              ),
              const Divider(),
              _FieldGrid(fields: fields),
              RestStopsField(
                stops: _restStops,
                showErrors: _showErrors,
                onAdd: _addRestStop,
                onRemove: _removeRestStop,
                onChanged: () => setState(() {}),
              ),
              if (_isEditing)
                Text(
                  _areCitiesLocked
                      ? 'لا يمكن تغيير الحافلة أو السائق بعد إنشاء الرحلة، ولا '
                            'المدن بعد حجز المقاعد.'
                      : 'لا يمكن تغيير الحافلة أو السائق بعد إنشاء الرحلة.',
                  style: BoraqText.bodySm.on(BoraqColors.onSurfaceVariant),
                ),
              if (_failure case final failure?)
                Text(failure, style: BoraqText.bodySm.on(BoraqColors.error)),
              const Divider(),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: BoraqSpacing.sm,
                runSpacing: BoraqSpacing.sm,
                children: [
                  if (widget.onCancelTrip != null)
                    TextButton(
                      key: const ValueKey('cancel-trip'),
                      onPressed: _isBusy ? null : _confirmCancellation,
                      style: TextButton.styleFrom(
                        foregroundColor: BoraqColors.error,
                        minimumSize: const Size(0, 38),
                      ),
                      child: const Text('إلغاء الرحلة'),
                    ),
                  OutlinedButton(
                    onPressed: _isBusy ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    child: Text(_isEditing ? 'إغلاق' : 'إلغاء'),
                  ),
                  FilledButton(
                    key: const ValueKey('submit-trip'),
                    onPressed: _isBusy ? null : _submit,
                    child: Text(
                      _isEditing ? 'حفظ التعديلات' : 'إضافة إلى الجدول',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.text, required this.onClose});

  final String text;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(text, style: BoraqText.titleLg.on(BoraqColors.onSurface)),
        ),
        IconButton(
          tooltip: 'إغلاق النافذة',
          onPressed: onClose,
          icon: const Icon(Icons.close, size: 20),
          color: BoraqColors.onSurfaceVariant,
        ),
      ],
    );
  }
}

/// Two columns of fields, or one on phones.
class _FieldGrid extends StatelessWidget {
  const _FieldGrid({required this.fields});

  final List<Widget> fields;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 440 ? 2 : 1;
        return Column(
          spacing: BoraqSpacing.md,
          children: [
            for (var start = 0; start < fields.length; start += columns)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: BoraqSpacing.md,
                children: [
                  for (final field in fields.skip(start).take(columns))
                    Expanded(child: field),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _Labelled extends StatelessWidget {
  const _Labelled({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BoraqSpacing.xs,
      children: [
        Text(label, style: BoraqText.labelMd.on(BoraqColors.onSurface)),
        child,
      ],
    );
  }
}

class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onChanged,
    this.error,
  });

  final String label;
  final T? value;
  final List<T> options;
  final String Function(T option) labelOf;

  /// Null when the value is locked.
  final ValueChanged<T>? onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return _Labelled(
      label: label,
      child: DropdownButtonFormField<T>(
        initialValue: value,
        isExpanded: true,
        isDense: true,
        borderRadius: BoraqRadius.control,
        dropdownColor: BoraqColors.surface,
        icon: const Icon(Icons.expand_more, size: 18),
        style: BoraqText.bodyMd.on(BoraqColors.onSurface),
        hint: Text(
          options.isEmpty ? 'لا توجد خيارات متاحة' : 'اختر من القائمة',
        ),
        decoration: InputDecoration(errorText: error, errorMaxLines: 2),
        items: [
          // The saved value stays shown even when it can no longer be chosen.
          for (final option in {?value, ...options})
            DropdownMenuItem(
              value: option,
              child: Text(
                labelOf(option),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: onChanged == null
            ? null
            : (option) => onChanged(option as T),
      ),
    );
  }
}

/// Date and time shown side by side, each opening its own picker.
class _DateTimeField extends StatelessWidget {
  const _DateTimeField({
    required this.label,
    required this.value,
    required this.firstDate,
    required this.onChanged,
    this.error,
  });

  final String label;
  final DateTime value;
  final DateTime firstDate;
  final ValueChanged<DateTime> onChanged;
  final String? error;

  Future<void> _pickDate(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: value,
      firstDate: value.isBefore(firstDate) ? value : firstDate,
      // Arrivals can fall just past the last departure day.
      lastDate: firstDate.add(tripPlanningHorizon + const Duration(days: 7)),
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
    return _Labelled(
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
