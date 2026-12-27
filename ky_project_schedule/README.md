# ky_project_schedule

Pure-Dart domain foundation for generic executable Project schedules.

## Ownership

This package owns the generic schedule aggregate and its invariants:

- schedule/task identity and opaque host revision tokens;
- task content, task/milestone kind, planned Project-calendar dates;
- lifecycle status, integer progress basis points and planning priority;
- opaque references to externally owned principals/resources;
- multi-edge finish-to-start dependencies and optional task hierarchy;
- validation of duplicate identities, dangling references and graph cycles.

It does not own Project portfolio/governance, Scrumboard boards or sprints,
Construction execution semantics, time tracking, identity records, authorization,
persistence, transport, audit/outbox, or Gantt presentation.

## Dependencies

The package depends only on `ky_project_core` for canonical `ProjectId` and
`ProjectCalendarDate`. It has no Flutter, Riverpod, Gantt, database, networking
or server dependency.

## Current milestone

M40 provides immutable domain values and aggregate invariant validation only.
Command envelopes, read ports, host adapters, serialization formats and
persistence are deliberately deferred to later milestones. No legacy data is
migrated and no Gantt write integration is enabled.

## Validation

From this directory:

```sh
dart pub get
dart format --output=none --set-exit-if-changed lib test
dart analyze
dart test
```
