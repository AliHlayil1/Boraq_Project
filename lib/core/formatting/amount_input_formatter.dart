import 'package:flutter/services.dart';

import 'boraq_formatters.dart';

/// Groups a typed whole amount in thousands and turns Arabic-Indic digits
/// into the Latin digits the app displays.
class AmountInputFormatter extends TextInputFormatter {
  const AmountInputFormatter();

  /// The database stores amounts with ten digits before the decimal point.
  static const _maxDigits = 10;
  static const _arabicIndicZero = 0x0660;

  /// The amount in [text], or 0 when it has no digits.
  static int parse(String text) => int.tryParse(_digits(text)) ?? 0;

  static String _digits(String text) => String.fromCharCodes([
    for (final rune in text.runes)
      if (rune >= 0x30 && rune <= 0x39)
        rune
      else if (rune >= _arabicIndicZero && rune <= _arabicIndicZero + 9)
        rune - _arabicIndicZero + 0x30,
  ]);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = _digits(newValue.text);
    if (digits.length > _maxDigits) return oldValue;
    final text = digits.isEmpty ? '' : BoraqFormat.number(int.parse(digits));

    // Keep the caret after the same digit it followed before grouping.
    final end = newValue.selection.end;
    final digitsAfterCaret = end < 0
        ? 0
        : _digits(newValue.text.substring(end)).length;
    var offset = text.length;
    for (var passed = 0; passed < digitsAfterCaret && offset > 0; offset--) {
      if (text[offset - 1] != ',') passed++;
    }
    // Before a separator, so that backspace always removes a digit.
    if (offset > 0 && text[offset - 1] == ',') offset--;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
