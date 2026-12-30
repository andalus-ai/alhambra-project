# M40 — Project Schedule domain aggregate

## Purpose

Introduce the framework-neutral domain model for a project schedule. The
aggregate is immutable: each successful change returns a new aggregate and
increments its in-memory revision exactly once.

## Model

- ProjectSchedule is scoped to an existing opaque ProjectId.
- ProjectScheduleTask contains a stable schedule-local ID, normalized title,
  optional timezone-free start/end dates, optional parent, lifecycle status,
  priority, and progress percentage.
- ProjectScheduleDependency is a directed edge with one of four standard
  dependency types and a signed calendar-day lag.
- Task hierarchy and dependency edges are separate relationships.

## Invariants

- Task IDs are unique within a schedule.
- Titles are non-empty after trimming.
- Progress is finite and between 0 and 100.
- Not-started tasks have zero progress; completed tasks have 100 percent.
- If both task dates exist, end date cannot precede start date.
- Parent and dependency endpoints must reference tasks in this schedule.
- Parent relationships cannot contain cycles.
- Dependency graph cannot contain self-edges, duplicate edges, or cycles.
- A task cannot be removed while another task or dependency references it.
- Revision is non-negative and increments on successful aggregate mutations.

## Boundaries

This is a pure Dart domain model. It does not own storage, revision concurrency
control, identity/authorization, audit/outbox, transaction management, workday
calendars, automatic date calculation, resource allocation, Gantt rendering,
or Construction-specific rules. Host commands must enforce optimistic
concurrency against persisted revisions; this in-memory revision is not a
distributed concurrency token.

## Validation

Unit tests cover immutable collections, task field validation, hierarchy and
dependency graph invariants, all dependency types, signed lag, mutation
revision behavior, and safe deletion.
