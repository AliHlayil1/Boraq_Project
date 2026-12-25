import 'package:boraq_project/core/time/syria_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('database times are shown as Syrian time, and written back', () {
    final shown = SyriaTime.parse('2026-12-31T22:30:00+00:00');
    expect(shown, DateTime(2027, 1, 1, 1, 30));
    expect(SyriaTime.toTimestamp(shown), '2026-12-31T22:30:00.000Z');
    // Also in summer: Syria no longer changes its clocks.
    expect(
      SyriaTime.parse('2026-07-01T10:00:00+00:00'),
      DateTime(2026, 7, 1, 13),
    );
  });
}
