# M40 — Project Schedule pure-Dart domain foundation

## Outcome

Create the first executable `ky_project_schedule` package in the dedicated
Project repository. This milestone implements immutable schedule/task values
and graph invariants only. It does not implement commands, persistence,
authorization, transport, Gantt integration or legacy migration.

## Package boundary

- `ky_project_schedule` owns generic schedule/task identity, task planning
  fields, progress/status/priority, external assignee references, dependency
  edges and optional task hierarchy.
- `ky_project_core` remains the canonical owner of `ProjectId` and
  `ProjectCalendarDate`; Schedule reuses those types.
- The package is pure Dart and has only a local dependency on
  `ky_project_core`.
- Board columns, Scrumboard sprint membership, Construction execution,
  time tracking, identity profiles, authorization, persistence and Gantt UI
  remain outside this package.

## Implemented invariants

- Schedule/task IDs and revision tokens are opaque, non-empty values.
- Task titles are normalized and non-empty.
- Planned dates are either both absent or both present and ordered.
- Milestones require equal start/finish dates.
- Progress is integer basis points in the inclusive range 0–10,000.
- Assignee references identify an external principal or resource without
  embedding identity data or permissions.
- Parent references must resolve inside the same schedule and hierarchy
  cycles are rejected.
- Dependency endpoints must resolve inside the schedule; self-edges,
  duplicate edges and dependency cycles are rejected.
- Schedule/task collections are exposed as unmodifiable lists.

## Explicitly deferred

- Command envelopes, idempotency request canonicalization and revision
  conflict results.
- Read ports, filters, paging and host authenticated scope.
- Persistence, transaction boundaries, audit/outbox and concrete adapters.
- Gantt multi-edge read/edit contracts.
- Legacy Project, Gantt, Scrumboard or Construction data migration.
- Working calendars, duration calculations, lag and non-finish-to-start
  dependency relations.

## Validation

The package includes focused unit tests and an isolated pure-Dart GitHub
Actions workflow for dependency resolution, formatting, analysis and tests.
No local Dart SDK execution is available in the current implementation
environment. The milestone is not considered validated until its workflow
passes.
