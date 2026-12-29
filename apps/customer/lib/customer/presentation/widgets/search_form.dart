import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'package:boraq_shared/core/formatting/boraq_formatters.dart';
import 'package:boraq_shared/core/forms/boraq_dropdown_field.dart';
import 'package:boraq_shared/core/forms/boraq_form_field.dart';
import 'package:boraq_shared/core/theme/boraq_theme.dart';
import 'package:boraq_shared/core/widgets/boraq_form_fields.dart';
import 'package:boraq_shared/features/trips/domain/entities/trips_overview.dart';

import '../../domain/customer_trip.dart';
import '../customer_providers.dart';

/// Cities, day and optionally the company to look for. Every part may stay
/// open, so that people can also just browse.
class SearchForm extends ConsumerStatefulWidget {
  const SearchForm({
    super.key,
    required this.initial,
    required this.onSearch,
    this.showsCompany = false,
  });

  final TripSearch initial;
  final ValueChanged<TripSearch> onSearch;
  final bool showsCompany;

  @override
  ConsumerState<SearchForm> createState() => _SearchFormState();
}

class _SearchFormState extends ConsumerState<SearchForm> {
  /// A list needs a value for its open choice.
  static const _any = '';

  late final _form = FormGroup(
    {
      'from': FormControl<String>(value: widget.initial.origin ?? _any),
      'to': FormControl<String>(value: widget.initial.destination ?? _any),
      'day': FormControl<DateTime>(value: widget.initial.day),
      'company': FormControl<String>(value: widget.initial.companyId ?? _any),
    },
    validators: [Validators.delegate(_citiesDiffer)],
  );

  static Map<String, dynamic>? _citiesDiffer(AbstractControl<dynamic> form) {
    final group = form as FormGroup;
    final from = group.control('from').value;
    return from != _any && from == group.control('to').value
        ? {'sameCity': true}
        : null;
  }

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  String? _chosen(String name) {
    final value = _form.control(name).value as String?;
    return value == _any ? null : value;
  }

  void _swap() {
    final from = _form.control('from');
    final to = _form.control('to');
    final origin = from.value;
    from.value = to.value;
    to.value = origin;
  }

  void _submit() {
    if (_form.invalid) {
      _form.markAllAsTouched();
      return;
    }
    widget.onSearch((
      origin: _chosen('from'),
      destination: _chosen('to'),
      day: _form.control('day').value as DateTime?,
      companyId: _chosen('company'),
    ));
  }

  Widget _city(String name, String label) => BoraqDropdownField<String>(
    key: ValueKey('search-$name'),
    formControlName: name,
    label: label,
    options: const [_any, ...syrianCities],
    labelOf: (city) => city == _any ? 'كل المدن' : city,
    formErrors: name == 'to'
        ? const {'sameCity': 'اختر وجهة مختلفة عن مدينة الانطلاق'}
        : const {},
  );

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(clockProvider)();
    final companies = widget.showsCompany
        ? ref.watch(companiesProvider).value ?? const <TravelCompany>[]
        : const <TravelCompany>[];
    return ReactiveForm(
      formGroup: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            spacing: BoraqSpacing.sm,
            children: [
              Expanded(
                child: Column(
                  spacing: 12,
                  children: [
                    _city('from', 'مدينة الانطلاق'),
                    _city('to', 'الوجهة'),
                  ],
                ),
              ),
              IconButton.outlined(
                key: const ValueKey('swap-cities'),
                tooltip: 'تبديل المدينتين',
                onPressed: _swap,
                icon: const Icon(Icons.swap_vert, color: BoraqColors.primary),
              ),
            ],
          ),
          _DayField(today: today),
          if (companies.isNotEmpty)
            BoraqDropdownField<String>(
              key: const ValueKey('search-company'),
              formControlName: 'company',
              label: 'شركة النقل',
              options: [_any, for (final company in companies) company.id],
              labelOf: (id) =>
                  companies
                      .where((company) => company.id == id)
                      .firstOrNull
                      ?.name ??
                  'كل الشركات',
            ),
          FilledButton.icon(
            key: const ValueKey('search'),
            onPressed: _submit,
            icon: const Icon(Icons.search, size: 20),
            label: const Text('بحث عن الرحلات'),
          ),
        ],
      ),
    );
  }
}

/// A day, or any.
class _DayField extends BoraqFormField<DateTime, DateTime> {
  _DayField({required DateTime today})
    : super(
        formControlName: 'day',
        builder: (field) {
          final day = field.value;
          Future<void> pick() async {
            final chosen = await showDatePicker(
              context: field.context,
              initialDate: day == null || day.isBefore(today) ? today : day,
              firstDate: today,
              lastDate: DateTime(today.year + 1, today.month, today.day),
            );
            if (chosen != null && field.mounted) field.didChange(chosen);
          }

          return BoraqLabelled(
            label: 'تاريخ السفر',
            child: Material(
              color: BoraqColors.surfaceContainerLow,
              shape: const RoundedRectangleBorder(
                borderRadius: BoraqRadius.control,
                side: BorderSide(color: BoraqColors.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const ValueKey('search-day'),
                onTap: pick,
                child: SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                          color: BoraqColors.onSurfaceVariant,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          day == null ? 'أي يوم' : BoraqFormat.longDate(day),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BoraqText.bodyMd.on(BoraqColors.onSurface),
                        ),
                      ),
                      if (day != null)
                        IconButton(
                          key: const ValueKey('any-day'),
                          tooltip: 'أي يوم',
                          onPressed: () => field.didChange(null),
                          icon: const Icon(Icons.close, size: 18),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
}
