# M39 — Project calendar date value

## Decision

Project planning uses civil Gregorian dates in the project's calendar. These
values are not instants and do not carry a timezone, UTC offset, time of day,
locale, or device setting.

## Added API

- ProjectCalendarDate: immutable year/month/day value, validated for years
  0001–9999 and real Gregorian month/day combinations.
- Canonical serialization is exactly YYYY-MM-DD; parsing rejects malformed,
  unpadded, whitespace-padded, and impossible dates.
- Ordering, equality, hash codes, and signed calendar-day distance are value
  operations. Leap years and month/year boundaries are covered by tests.
- ProjectCalendarDateRange: inclusive range with separate elapsedDays
  (date boundaries) and dayCount (inclusive number of dates).

## Compatibility and migration

The existing ProjectDateRange(DateTime start, DateTime end) remains
unchanged. It is a legacy compatibility API and is not silently replaced or
reinterpreted. New domain contracts should use ProjectCalendarDate and
ProjectCalendarDateRange.

Explicit bridge methods are provided:
- ProjectCalendarDate.fromDateTime copies the DateTime's displayed
  year/month/day fields without converting zones. The caller must establish
  that those fields represent the intended project-calendar date.
- toUtcDateTime creates a UTC-midnight carrier for legacy APIs only. It is
  not an instant representation of local midnight.

No automatic conversion of persisted timestamps, task due dates, or
Construction schedules is included. A consumer-by-consumer migration requires
source timezone and storage semantics to be established first.

## Boundaries

This package remains pure Dart. No timezone database, locale/calendar engine,
Flutter dependency, persistence adapter, task aggregate, or Gantt integration
is introduced. Project schedule ownership and host authorization/transactions
remain outside Project Core.

## Validation

The new test suite covers Gregorian validation, leap years, strict parsing,
ordering, equality, day distances, inclusive ranges, milestone ranges, and
legacy conversion boundaries. CI is configured by M38; no local SDK execution
is claimed by this milestone.
