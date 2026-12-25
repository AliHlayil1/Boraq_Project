import 'package:boraq_project/core/formatting/boraq_formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('groups thousands and appends the Syrian pound symbol', () {
    expect(BoraqFormat.syp(18450000), '18,450,000 ل.س');
    expect(BoraqFormat.syp(950), '950 ل.س');
    expect(BoraqFormat.number(1245), '1,245');
  });

  test('formats dates with Syrian month names', () {
    expect(
      BoraqFormat.longDate(DateTime(2026, 12, 25)),
      'الجمعة، 25 كانون الأول 2026',
    );
    expect(
      BoraqFormat.dateAndTime(DateTime(2026, 1, 5, 8, 3)),
      '2026/01/05 • 08:03',
    );
  });

  test('inflects seat counts by Arabic number rules', () {
    expect(BoraqFormat.seats(0), 'مكتملة');
    expect(BoraqFormat.seats(1), 'مقعد واحد');
    expect(BoraqFormat.seats(2), 'مقعدان');
    expect(BoraqFormat.seats(6), '6 مقاعد');
    expect(BoraqFormat.seats(18), '18 مقعداً');
    expect(BoraqFormat.seats(100), '100 مقعد');
  });

  test('signed percentages drop needless decimals and stay left-to-right', () {
    expect(BoraqFormat.signedPercent(8), '\u2066+8%\u2069');
    expect(BoraqFormat.signedPercent(9.5), '\u2066+9.5%\u2069');
    expect(BoraqFormat.signedPercent(-3), '\u2066-3%\u2069');
  });

  test('isolates booking references inside Arabic sentences', () {
    expect(
      BoraqFormat.isolateReferences('حجز #BRQ-9421 جديد'),
      'حجز \u2066#BRQ-9421\u2069 جديد',
    );
  });
}
