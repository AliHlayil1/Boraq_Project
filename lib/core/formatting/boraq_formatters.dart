/// Display formatting shared by all Boraq screens: Latin digits, 24-hour time,
/// Syrian month names and Syrian pounds.
abstract final class BoraqFormat {
  static const _months = [
    'كانون الثاني',
    'شباط',
    'آذار',
    'نيسان',
    'أيار',
    'حزيران',
    'تموز',
    'آب',
    'أيلول',
    'تشرين الأول',
    'تشرين الثاني',
    'كانون الأول',
  ];

  static const _weekdays = [
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static final _thousands = RegExp(r'\B(?=(\d{3})+$)');
  static final _reference = RegExp(r'#[A-Z]+-\d+');

  static String number(int value) =>
      value.toString().replaceAll(_thousands, ',');

  static String syp(int amount) => '${number(amount)} ل.س';

  static String signedPercent(double value) {
    final digits = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
    return ltr('${value > 0 ? '+' : ''}$digits%');
  }

  static String month(DateTime date) => _months[date.month - 1];

  /// [weekday] uses the [DateTime.weekday] numbering.
  static String weekday(int weekday) => _weekdays[weekday - 1];

  static String longDate(DateTime date) =>
      '${weekday(date.weekday)}، ${date.day} ${month(date)} ${date.year}';

  static String time(DateTime date) =>
      '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';

  static String dateAndTime(DateTime date) =>
      '${BoraqFormat.date(date)} • ${time(date)}';

  static String seats(int count) => switch (count) {
    0 => 'مكتملة',
    1 => 'مقعد واحد',
    2 => 'مقعدان',
    _ =>
      '$count ${_counted(count, few: 'مقاعد', many: 'مقعداً', other: 'مقعد')}',
  };

  static String trips(int count) => switch (count) {
    1 => 'رحلة واحدة',
    2 => 'رحلتان',
    _ =>
      '${number(count)} '
          '${_counted(count, few: 'رحلات', many: 'رحلة', other: 'رحلة')}',
  };

  static String buses(int count) => switch (count) {
    1 => 'حافلة واحدة',
    2 => 'حافلتان',
    _ =>
      '${number(count)} '
          '${_counted(count, few: 'حافلات', many: 'حافلة', other: 'حافلة')}',
  };

  static String drivers(int count) => switch (count) {
    1 => 'سائق واحد',
    2 => 'سائقان',
    _ =>
      '${number(count)} '
          '${_counted(count, few: 'سائقين', many: 'سائقاً', other: 'سائق')}',
  };

  static String bookings(int count) => switch (count) {
    1 => 'حجز واحد',
    2 => 'حجزان',
    _ =>
      '${number(count)} '
          '${_counted(count, few: 'حجوزات', many: 'حجزاً', other: 'حجز')}',
  };

  static String passengers(int count) => switch (count) {
    1 => 'مسافر واحد',
    2 => 'مسافران',
    _ =>
      '${number(count)} '
          '${_counted(count, few: 'مسافرين', many: 'مسافراً', other: 'مسافر')}',
  };

  static String date(DateTime date) =>
      '${date.year}/${_twoDigits(date.month)}/${_twoDigits(date.day)}';

  /// Keeps [text] left-to-right inside Arabic text.
  static String ltr(String text) => '\u2066$text\u2069';

  /// Stops the bidi algorithm from moving the `#` of references such as
  /// `#BRQ-9421` to the wrong side.
  static String isolateReferences(String text) =>
      text.replaceAllMapped(_reference, (match) => ltr(match[0]!));

  static String _twoDigits(int value) => value.toString().padLeft(2, '0');

  static String _counted(
    int count, {
    required String few,
    required String many,
    required String other,
  }) {
    final remainder = count % 100;
    if (remainder >= 3 && remainder <= 10) return few;
    if (remainder >= 11) return many;
    return other;
  }
}
