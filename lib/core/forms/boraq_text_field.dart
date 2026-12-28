import 'package:material_ui/material_ui.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../formatting/amount_input_formatter.dart';
import '../formatting/boraq_formatters.dart';
import '../theme/boraq_theme.dart';
import 'boraq_form_field.dart';

/// Text bound to a control. A `BoraqTextField<int>` holds a whole amount.
class BoraqTextField<T> extends BoraqFormField<T, String> {
  BoraqTextField({
    super.key,
    required super.formControlName,
    super.validationMessages,
    super.formErrors,
    this.hintText,
    this.suffixText,
    this.suffixIcon,
    this.keyboardType,
    this.textInputAction,
    this.textDirection,
    this.autofillHints,
    this.isObscured = false,
    this.autofocus = false,
    this.maxLength,
    this.onSubmitted,
  }) : super(
         builder: (field) => (field as _BoraqTextFieldState<T>)._buildField(),
       );

  final String? hintText;
  final String? suffixText;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextDirection? textDirection;
  final Iterable<String>? autofillHints;

  /// Hides the text, as for passwords.
  final bool isObscured;
  final bool autofocus;
  final int? maxLength;
  final VoidCallback? onSubmitted;

  @override
  ReactiveFormFieldState<T, String> createState() => _BoraqTextFieldState<T>();
}

class _BoraqTextFieldState<T> extends BoraqFormFieldState<T, String> {
  final _text = TextEditingController();

  bool get _isAmount => control is FormControl<int>;

  @override
  void initState() {
    super.initState();
    _text.text = value ?? '';
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  ControlValueAccessor<T, String> selectValueAccessor() => _isAmount
      ? _AmountAccessor() as ControlValueAccessor<T, String>
      : super.selectValueAccessor();

  @override
  void onControlValueChanged(dynamic value) {
    _text.text = value as String? ?? '';
    super.onControlValueChanged(value);
  }

  Widget _buildField() {
    final widget = this.widget as BoraqTextField<T>;
    final onSubmitted = widget.onSubmitted;
    return TextField(
      controller: _text,
      enabled: control.enabled,
      onChanged: didChange,
      onSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
      keyboardType: _isAmount ? TextInputType.number : widget.keyboardType,
      inputFormatters: _isAmount ? const [AmountInputFormatter()] : null,
      textInputAction: widget.textInputAction,
      textDirection: widget.textDirection,
      autofillHints: widget.autofillHints,
      autocorrect: !widget.isObscured,
      enableSuggestions: !widget.isObscured,
      obscureText: widget.isObscured,
      autofocus: widget.autofocus,
      maxLength: widget.maxLength,
      style: BoraqText.bodyMd.on(BoraqColors.onSurface),
      decoration: InputDecoration(
        hintText: widget.hintText,
        suffixText: widget.suffixText,
        suffixIcon: widget.suffixIcon,
        counterText: '',
        errorText: errorText,
        errorMaxLines: 2,
      ),
    );
  }
}

class _AmountAccessor extends ControlValueAccessor<int, String> {
  @override
  String modelToViewValue(int? modelValue) =>
      modelValue == null ? '' : BoraqFormat.number(modelValue);

  @override
  int? viewToModelValue(String? viewValue) =>
      viewValue == null || viewValue.isEmpty
      ? null
      : AmountInputFormatter.parse(viewValue);
}
