# ky_project_schedule

Pure-Dart domain and read-contract foundation for generic executable Project schedules.

## Ownership

This package owns the generic schedule aggregate and its invariants, plus
storage-neutral read projections and query/port contracts:

- schedule/task identity and opaque host revision tokens;
- task content, task/milestone kind, planned Project-calendar dates;
- lifecycle status, integer progress basis points and planning priority;
- opaque references to externally owned principals/resources;
- multi-edge finish-to-start dependencies and optional task hierarchy;
- immutable schedule/task read projections and bounded task filters;
- explicit found/not-found/failure outcomes and a read-port interface.

It does not own Project portfolio/governance, Scrumboard boards or sprints,
Construction execution semantics, time tracking, identity records, authorization,
persistence, transport, audit/outbox, or Gantt presentation.

## Dependencies

The package depends only on `ky_project_core` for canonical `ProjectId` and
`ProjectCalendarDate`. It has no Flutter, Riverpod, Gantt, database, networking
or server dependency.

## Milestones

- M40: immutable domain values and aggregate invariant validation.
- M41: immutable read projections, bounded filters, deterministic ordering
  requirements, explicit read outcomes and the storage-neutral read port.

Command envelopes, persistence adapters, serialization formats and host
composition remain separate milestones. No legacy data is migrated and no
Gantt write integration is enabled.

## Read contract rules

Adapters must enforce authenticated tenant/workspace/principal scope outside
caller-supplied identifiers, filter before applying limits, use task ID as a
stable final sort tie-breaker, and map backend exceptions to stable failure
codes. A not-found result must not reveal records outside the caller's scope.

## Validation

From this directory:

```sh
dart pub get
dart format --output=none --set-exit-if-changed lib test
dart analyze
dart test
```
