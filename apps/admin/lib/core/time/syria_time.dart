/// Boraq shows and enters every time as Syrian wall-clock time, wherever the
/// device is. Syria stays on UTC+3 all year.
abstract final class SyriaTime {
  static const _offset = Duration(hours: 3);

  static DateTime now() => fromInstant(DateTime.now());

  static DateTime fromInstant(DateTime instant) {
    final time = instant.toUtc().add(_offset);
    return DateTime(
      time.year,
      time.month,
      time.day,
      time.hour,
      time.minute,
      time.second,
    );
  }

  /// Reads a database timestamp.
  static DateTime parse(String timestamp) =>
      fromInstant(DateTime.parse(timestamp));

  /// Writes a wall-clock [time] as a database timestamp.
  static String toTimestamp(DateTime time) => DateTime.utc(
    time.year,
    time.month,
    time.day,
    time.hour,
    time.minute,
    time.second,
  ).subtract(_offset).toIso8601String();
}
