import 'package:test/test.dart';
import 'package:ky_project_core/ky_project_core.dart';

void main() {
  group('ProjectCalendarDate', () {
    test('compares and serializes canonical ISO dates', () {
      final date = ProjectCalendarDate(year: 2026, month: 2, day: 3);
      expect(date.toString(), '2026-02-03');
      expect(ProjectCalendarDate.parse('2026-02-03'), date);
      expect(date.toUtcDateTime(), DateTime.utc(2026, 2, 3));
    });

    test('validates Gregorian dates and leap years', () {
      expect(
        () => ProjectCalendarDate(year: 2025, month: 2, day: 29),
        throwsArgumentError,
      );
      expect(
        ProjectCalendarDate(year: 2024, month: 2, day: 29).toString(),
        '2024-02-29',
      );
      expect(
        () => ProjectCalendarDate(year: 2026, month: 4, day: 31),
        throwsArgumentError,
      );
      expect(
        () => ProjectCalendarDate(year: 1900, month: 2, day: 29),
        throwsArgumentError,
      );
      expect(
        ProjectCalendarDate(year: 2000, month: 2, day: 29).toString(),
        '2000-02-29',
      );
      expect(
        () => ProjectCalendarDate(year: 0, month: 1, day: 1),
        throwsArgumentError,
      );
      expect(
        () => ProjectCalendarDate(year: 10000, month: 1, day: 1),
        throwsArgumentError,
      );
    });

    test('rejects non-canonical and invalid serialized dates', () {
      for (final value in [
        '2026-2-03',
        ' 2026-02-03',
        '2026-02-30',
        '2026/02/03',
        '2026-02-03\n',
      ]) {
        expect(() => ProjectCalendarDate.parse(value), throwsFormatException);
      }
    });

    test(
      'converts legacy DateTime using its calendar fields without timezone conversion',
      () {
        final local = DateTime(2026, 7, 9, 23, 45);
        expect(
          ProjectCalendarDate.fromDateTime(local).toString(),
          '2026-07-09',
        );
      },
    );

    test('computes signed day distances across month and year boundaries', () {
      final before = ProjectCalendarDate(year: 2026, month: 12, day: 31);
      final after = ProjectCalendarDate(year: 2027, month: 1, day: 2);
      expect(before.daysUntil(after), 2);
      expect(after.daysUntil(before), -2);
      expect(before < after, isTrue);
    });

    test('supports day distances across the full supported year range', () {
      final first = ProjectCalendarDate(year: 1, month: 1, day: 1);
      final last = ProjectCalendarDate(year: 9999, month: 12, day: 31);
      expect(first.daysUntil(last), 3652058);
    });

    test('uses value equality and matching hash codes', () {
      final first = ProjectCalendarDate(year: 2026, month: 8, day: 1);
      final second = ProjectCalendarDate.parse('2026-08-01');
      expect(first, second);
      expect(first.hashCode, second.hashCode);
    });
  });

  group('ProjectCalendarDateRange', () {
    final start = ProjectCalendarDate(year: 2026, month: 1, day: 10);
    final end = ProjectCalendarDate(year: 2026, month: 1, day: 15);

    test(
      'is inclusive and counts day boundaries separately from day count',
      () {
        final range = ProjectCalendarDateRange(start: start, end: end);
        expect(range.elapsedDays, 5);
        expect(range.dayCount, 6);
        expect(range.contains(start), isTrue);
        expect(range.contains(end), isTrue);
        expect(
          range.contains(ProjectCalendarDate(year: 2026, month: 1, day: 16)),
          isFalse,
        );
      },
    );

    test('supports a one-day milestone range', () {
      final range = ProjectCalendarDateRange(start: start, end: start);
      expect(range.elapsedDays, 0);
      expect(range.dayCount, 1);
    });

    test('rejects reversed ranges', () {
      expect(
        () => ProjectCalendarDateRange(start: end, end: start),
        throwsArgumentError,
      );
    });
  });
}
