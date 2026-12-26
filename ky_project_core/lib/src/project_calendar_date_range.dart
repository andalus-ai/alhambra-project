import 'project_calendar_date.dart';

/// An inclusive range of timezone-free project calendar dates.
final class ProjectCalendarDateRange {
  ProjectCalendarDateRange({required this.start, required this.end}) {
    if (end < start) {
      throw ArgumentError.value(end, 'end', 'must be on or after start');
    }
  }

  final ProjectCalendarDate start;
  final ProjectCalendarDate end;

  /// Number of calendar-day boundaries between the endpoints.
  int get elapsedDays => start.daysUntil(end);

  /// Number of dates in the inclusive range.
  int get dayCount => elapsedDays + 1;

  bool contains(ProjectCalendarDate date) => date >= start && date <= end;

  @override
  bool operator ==(Object other) =>
      other is ProjectCalendarDateRange &&
      start == other.start &&
      end == other.end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => '$start..$end';
}
