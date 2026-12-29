import 'package:reactive_forms/reactive_forms.dart';

/// Base of the Boraq form fields. The ready-made widgets of reactive_forms use
/// Flutter's bundled Material library, which ignores this app's theme.
///
/// Errors appear once the control is touched, which happens on submitting.
class BoraqFormField<T, V> extends ReactiveFormField<T, V> {
  BoraqFormField({
    super.key,
    required String super.formControlName,
    super.validationMessages,
    this.formErrors = const {},
    required super.builder,
  });

  /// Messages for errors of the whole form that this field should show.
  final Map<String, String> formErrors;

  @override
  ReactiveFormFieldState<T, V> createState() => BoraqFormFieldState<T, V>();
}

class BoraqFormFieldState<T, V> extends ReactiveFormFieldState<T, V> {
  @override
  String? get errorText {
    // Listens to the form, whose own errors depend on other fields too.
    final errors = ReactiveForm.of(context)?.errors ?? const {};
    final own = super.errorText;
    if (own != null || !touched) return own;
    for (final entry in (widget as BoraqFormField<T, V>).formErrors.entries) {
      if (errors.containsKey(entry.key)) return entry.value;
    }
    return null;
  }

  @override
  void onControlValueChanged(dynamic value) {
    super.onControlValueChanged(value);
    setState(() {});
  }

  @override
  void didChange(V? value) {
    super.didChange(value);
    setState(() {});
  }
}
