# ky_project_schedule

Pure-Dart domain and application contracts for generic executable Project schedules.

## Ownership

This package owns the generic schedule aggregate and its invariants:

- schedule/task identity and opaque host revision tokens;
- task content, task/milestone kind, planned Project-calendar dates;
- lifecycle status, integer progress basis points and planning priority;
- opaque references to externally owned principals/resources;
- multi-edge dependencies and optional task hierarchy;
- validation of duplicate identities, dangling references and graph cycles.

It also defines storage-neutral read and command ports. It does not own Project
portfolio/governance, Scrumboard boards or sprints, Construction execution
semantics, time tracking, identity records, authorization, persistence,
transport, audit/outbox, or Gantt presentation.

## Dependencies

The package depends only on `ky_project_core` for canonical `ProjectId` and
`ProjectCalendarDate`. It has no Flutter, Riverpod, Gantt, database, networking
or server dependency.

## Current milestone

M40 provides immutable schedule domain values. M42 adds command envelopes,
revision-aware mutation contracts, explicit command outcomes and read/command
ports. Host adapters remain responsible for authenticated scope, authorization,
transactional persistence, revision allocation, idempotency retention and
audit/outbox coupling. No database adapter, transport serialization, legacy
data migration or Gantt write integration is included.

## Validation

From this directory:

```sh
dart pub get
dart format --output=none --set-exit-if-changed lib test
dart analyze
dart test
```
