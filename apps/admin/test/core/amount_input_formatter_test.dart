import 'package:boraq_project/core/formatting/amount_input_formatter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const formatter = AmountInputFormatter();

  TextEditingValue type(String text, {int? caret}) =>
      formatter.formatEditUpdate(
        const TextEditingValue(text: 'old'),
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: caret ?? text.length),
        ),
      );

  test('groups thousands and drops other characters', () {
    expect(type('150000').text, '150,000');
    expect(type('-1a5').text, '15');
    expect(type('').text, '');
  });

  test('accepts Arabic-Indic digits', () {
    expect(type('١٥٠٠٠٠').text, '150,000');
    expect(AmountInputFormatter.parse('١٥٠'), 150);
  });

  test('keeps the caret beside the digit it followed', () {
    // 9 typed after the 1 of "1,000".
    final value = type('19,000', caret: 2);
    expect(value.text, '19,000');
    expect(value.selection.end, 2);
    expect(type('1234', caret: 1).selection.end, 1);
  });

  test('never leaves the caret right after a separator', () {
    // Backspace there would only remove the comma, which comes straight back.
    expect(type('1000', caret: 1).selection.end, 1);
  });

  test('refuses more digits than the database stores', () {
    expect(type('12345678901').text, 'old');
  });

  test('parses text without digits as zero', () {
    expect(AmountInputFormatter.parse(''), 0);
  });
}
