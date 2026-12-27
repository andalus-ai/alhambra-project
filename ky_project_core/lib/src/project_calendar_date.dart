/// A timezone-free Gregorian calendar date used by project planning.
///
/// A [ProjectCalendarDate] represents a civil date, not an instant. It has no
/// time-of-day, UTC offset, locale, or device-timezone component.
final class ProjectCalendarDate implements Comparable<ProjectCalendarDate> {
  ProjectCalendarDate({
    required this.year,
    required this.month,
    required this.day,
  }) {
    if (year < 1 || year > 9999) {
      throw ArgumentError.value(year, 'year', 'must be between 1 and 9999');
    }
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'must be between 1 and 12');
    }
    final lastDay = _daysInMonth(year, month);
    if (day < 1 || day > lastDay) {
      throw ArgumentError.value(day, 'day', 'is not valid for this month');
    }
  }

  final int year;
  final int month;
  final int day;

  /// Parses the canonical ISO-8601 date form YYYY-MM-DD.
  ///
  /// Non-canonical forms (including whitespace and unpadded fields) are
  /// rejected rather than silently normalized.
  factory ProjectCalendarDate.parse(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null || match.end != value.length) {
      throw FormatException('Expected date in YYYY-MM-DD format', value);
    }
    try {
      return ProjectCalendarDate(
        year: int.parse(match.group(1)!),
        month: int.parse(match.group(2)!),
        day: int.parse(match.group(3)!),
      );
    } on ArgumentError {
      throw FormatException('Invalid Gregorian calendar date', value);
    }
  }

  /// Converts a legacy DateTime by retaining its displayed calendar fields.
  ///
  /// This is an explicit compatibility boundary: no timezone conversion is
  /// performed. Callers must decide whether the source DateTime's fields
  /// represent the intended project-calendar date.
  factory ProjectCalendarDate.fromDateTime(DateTime value) =>
      ProjectCalendarDate(
        year: value.year,
        month: value.month,
        day: value.day,
      );

  /// Creates a UTC DateTime carrier for APIs that require a DateTime.
  ///
  /// The returned value is a date carrier at UTC midnight, not a persisted
  /// instant and must not be interpreted as a user's local midnight.
  DateTime toUtcDateTime() => DateTime.utc(year, month, day);

  @override
  int compareTo(ProjectCalendarDate other) {
    final yearOrder = year.compareTo(other.year);
    if (yearOrder != 0) return yearOrder;
    final monthOrder = month.compareTo(other.month);
    if (monthOrder != 0) return monthOrder;
    return day.compareTo(other.day);
  }

  bool operator <(ProjectCalendarDate other) => compareTo(other) < 0;
  bool operator <=(ProjectCalendarDate other) => compareTo(other) <= 0;
  bool operator >(ProjectCalendarDate other) => compareTo(other) > 0;
  bool operator >=(ProjectCalendarDate other) => compareTo(other) >= 0;

  /// Returns the signed number of calendar days from this date to [other].
  ///
  /// Uses a Gregorian day ordinal instead of Duration so the full supported
  /// year range does not overflow Duration's microsecond representation.
  int daysUntil(ProjectCalendarDate other) => other._dayOrdinal - _dayOrdinal;

  int get _dayOrdinal {
    final previousYear = year - 1;
    final daysBeforeYear =
        365 * previousYear +
        previousYear ~/ 4 -
        previousYear ~/ 100 +
        previousYear ~/ 400;
    const daysBeforeMonth = <int>[
      0,
      31,
      59,
      90,
      120,
      151,
      181,
      212,
      243,
      273,
      304,
      334,
    ];
    final leapAdjustment = month > 2 && _isLeapYear(year) ? 1 : 0;
    return daysBeforeYear +
        daysBeforeMonth[month - 1] +
        leapAdjustment +
        day -
        1;
  }

  static int _daysInMonth(int year, int month) {
    if (month == 2) return _isLeapYear(year) ? 29 : 28;
    if (const [4, 6, 9, 11].contains(month)) return 30;
    return 31;
  }

  static bool _isLeapYear(int value) =>
      value % 4 == 0 && (value % 100 != 0 || value % 400 == 0);

  @override
  bool operator ==(Object other) =>
      other is ProjectCalendarDate &&
      year == other.year &&
      month == other.month &&
      day == other.day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() {
    final paddedYear = year.toString().padLeft(4, '0');
    final paddedMonth = month.toString().padLeft(2, '0');
    final paddedDay = day.toString().padLeft(2, '0');
    return '$paddedYear-$paddedMonth-$paddedDay';
  }
}
