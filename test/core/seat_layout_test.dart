import 'package:boraq_project/core/seating/seat_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<String> numbers(SeatLayout layout) =>
      layout.seats.map((seat) => seat.number).toList();

  test('templates leave an aisle and number from the front', () {
    final twoTwo = SeatLayout.fromTemplate(SeatTemplate.twoTwo, rows: 11);
    expect(twoTwo.seats, hasLength(44));
    expect(twoTwo.columns, 5);
    expect(twoTwo.seatAt(1, 3), isNull);
    expect(twoTwo.seatAt(2, 1)!.number, '5');
    expect(twoTwo.pattern, '2+2');
    for (final (template, pattern, count) in [
      (SeatTemplate.twoOne, '2+1', 30),
      (SeatTemplate.vip, '1+1', 20),
    ]) {
      final layout = SeatLayout.fromTemplate(template, rows: 10);
      expect(layout.pattern, pattern);
      expect(layout.seats, hasLength(count));
    }
  });

  test('automatic numbers stay in order as seats come and go', () {
    final layout = SeatLayout.fromTemplate(SeatTemplate.twoTwo, rows: 2);
    final withoutSecond = layout.toggled(1, 2);
    expect(numbers(withoutSecond), ['1', '2', '3', '4', '5', '6', '7']);
    final backRow = layout.toggled(2, 3); // Five across the back.
    expect(backRow.seats, hasLength(9));
    expect(backRow.seatAt(2, 5)!.number, '9');
    expect(backRow.pattern, '2+2');
  });

  test('numbers chosen by hand survive other changes', () {
    var layout = SeatLayout.fromTemplate(SeatTemplate.vip, rows: 2);
    layout = layout.withNumber(layout.seatAt(1, 1)!, 'A1');
    expect(numbers(layout), ['A1', '2', '3', '4']);
    expect(numbers(layout.toggled(1, 3)), ['A1', '3', '4']);
    // A new seat takes the first number nobody has.
    expect(numbers(layout.toggled(1, 2)), ['A1', '1', '2', '3', '4']);
    expect(numbers(layout.renumbered()), ['1', '2', '3', '4']);
  });

  test('resizing repeats the last row and drops what no longer fits', () {
    final layout = SeatLayout.fromTemplate(SeatTemplate.twoOne, rows: 2);
    final longer = layout.resized(rows: 4);
    expect(longer.seats, hasLength(12));
    expect(longer.pattern, '2+1');
    expect(numbers(longer).toSet(), hasLength(12));
    expect(layout.resized(rows: 1).seats, hasLength(3));
    expect(layout.resized(columns: 2).pattern, '2');
    expect(layout.resized(columns: 5).seats, hasLength(6));
  });

  test('a layout survives being saved and read', () {
    final layout = SeatLayout.fromTemplate(SeatTemplate.vip, rows: 1);
    expect(layout.toJson(), {
      'rows': 1,
      'columns': 3,
      'seats': [
        {'number': '1', 'row': 1, 'column': 1},
        {'number': '2', 'row': 1, 'column': 3},
      ],
    });
    expect(SeatLayout.fromJson(layout.toJson()).toJson(), layout.toJson());
  });

  test('a layout without seats has no pattern', () {
    expect(SeatLayout(rows: 2, columns: 2, seats: const []).pattern, '');
  });
}
