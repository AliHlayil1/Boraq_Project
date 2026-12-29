/// Starting points for a layout; every one can be changed afterwards. The
/// groups are the seats on each side of an aisle.
enum SeatTemplate {
  twoTwo('2+2', [2, 2]),
  twoOne('2+1', [2, 1]),
  vip('VIP', [1, 1]);

  const SeatTemplate(this.label, this.groups);

  final String label;
  final List<int> groups;
}

class Seat {
  const Seat({required this.number, required this.row, required this.column});

  /// As printed on the seat; unique within a bus.
  final String number;

  /// From 1 at the front.
  final int row;

  /// From 1 at the left of a passenger facing forward.
  final int column;
}

/// Where the seats of a bus are. Places without a seat are aisle or doors.
class SeatLayout {
  SeatLayout({
    required this.rows,
    required this.columns,
    required Iterable<Seat> seats,
  }) : seats = List.unmodifiable(
         seats.toList()..sort(
           (a, b) => a.row != b.row
               ? a.row.compareTo(b.row)
               : a.column.compareTo(b.column),
         ),
       );

  factory SeatLayout.fromTemplate(SeatTemplate template, {required int rows}) {
    final columns = <int>[];
    var column = 1;
    for (final group in template.groups) {
      for (var i = 0; i < group; i++) {
        columns.add(column++);
      }
      column++; // The aisle.
    }
    return SeatLayout(
      rows: rows,
      columns: columns.last,
      seats: [
        for (var row = 1; row <= rows; row++)
          for (final column in columns)
            Seat(number: '', row: row, column: column),
      ],
    ).renumbered();
  }

  factory SeatLayout.fromJson(Map<String, dynamic> json) => SeatLayout(
    rows: json['rows'] as int,
    columns: json['columns'] as int,
    seats: [
      for (final seat in (json['seats'] as List).cast<Map<String, dynamic>>())
        Seat(
          number: seat['number'] as String,
          row: seat['row'] as int,
          column: seat['column'] as int,
        ),
    ],
  );

  static const maxRows = 20;
  static const maxColumns = 6;

  final int rows;
  final int columns;

  /// From front to back, and left to right within a row.
  final List<Seat> seats;

  Map<String, dynamic> toJson() => {
    'rows': rows,
    'columns': columns,
    'seats': [
      for (final seat in seats)
        {'number': seat.number, 'row': seat.row, 'column': seat.column},
    ],
  };

  Seat? seatAt(int row, int column) {
    for (final seat in seats) {
      if (seat.row == row && seat.column == column) return seat;
    }
    return null;
  }

  bool hasNumber(String number) => seats.any((seat) => seat.number == number);

  /// The commonest row, such as `2+2`; empty without seats.
  String get pattern {
    final counts = <String, int>{};
    for (var row = 1; row <= rows; row++) {
      final groups = <int>[];
      var isInGroup = false;
      for (var column = 1; column <= columns; column++) {
        final isSeat = seatAt(row, column) != null;
        if (isSeat && isInGroup) {
          groups.last++;
        } else if (isSeat) {
          groups.add(1);
        }
        isInGroup = isSeat;
      }
      if (groups.isEmpty) continue;
      counts.update(groups.join('+'), (count) => count + 1, ifAbsent: () => 1);
    }
    var pattern = '';
    for (final entry in counts.entries) {
      if (entry.value > (counts[pattern] ?? 0)) pattern = entry.key;
    }
    return pattern;
  }

  /// Numbers the seats 1, 2, 3… from front to back.
  SeatLayout renumbered() => _with(
    seats: [
      for (final (index, seat) in seats.indexed)
        Seat(number: '${index + 1}', row: seat.row, column: seat.column),
    ],
  );

  /// Adds a seat at an empty place, or removes the one there.
  SeatLayout toggled(int row, int column) {
    final existing = seatAt(row, column);
    return _keepingOrder(
      _with(
        seats: existing != null
            ? seats.where((seat) => seat != existing)
            : [
                ...seats,
                Seat(number: _unusedNumber(seats), row: row, column: column),
              ],
      ),
    );
  }

  /// Seats outside the new size are removed. Added rows repeat the last one.
  SeatLayout resized({int? rows, int? columns}) {
    final newRows = rows ?? this.rows;
    final newColumns = columns ?? this.columns;
    final result = [
      for (final seat in seats)
        if (seat.row <= newRows && seat.column <= newColumns) seat,
    ];
    final lastRow = result.where((seat) => seat.row == this.rows).toList();
    for (var row = this.rows + 1; row <= newRows; row++) {
      for (final seat in lastRow) {
        result.add(
          Seat(number: _unusedNumber(result), row: row, column: seat.column),
        );
      }
    }
    return _keepingOrder(
      SeatLayout(rows: newRows, columns: newColumns, seats: result),
    );
  }

  /// Gives [seat] another number, which must not be in use.
  SeatLayout withNumber(Seat seat, String number) {
    assert(seat.number == number || !hasNumber(number));
    return _with(
      seats: [
        for (final other in seats)
          other == seat
              ? Seat(number: number, row: seat.row, column: seat.column)
              : other,
      ],
    );
  }

  SeatLayout _with({required Iterable<Seat> seats}) =>
      SeatLayout(rows: rows, columns: columns, seats: seats);

  /// Closes the gaps in [changed] unless someone chose the numbers by hand.
  SeatLayout _keepingOrder(SeatLayout changed) {
    final isInOrder = seats.indexed.every(
      (entry) => entry.$2.number == '${entry.$1 + 1}',
    );
    return isInOrder ? changed.renumbered() : changed;
  }

  static String _unusedNumber(List<Seat> seats) {
    final used = {for (final seat in seats) seat.number};
    var number = 1;
    while (used.contains('$number')) {
      number++;
    }
    return '$number';
  }
}
