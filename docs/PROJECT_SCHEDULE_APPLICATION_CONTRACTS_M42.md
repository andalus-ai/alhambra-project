# Project Schedule application contracts — M42

## Scope

M42 adds storage-neutral application boundaries to `ky_project_schedule`.
The package remains pure Dart and depends only on `ky_project_core`.

## Contracts

- `ProjectScheduleReadPort` exposes schedule lookup and listing for a Project.
- `ProjectScheduleCommandPort` is the single mutation boundary.
- Commands cover schedule creation, task replacement/removal and dependency
  addition/removal.
- Every mutation has a caller-generated idempotency key. Updates/removals carry
  the expected opaque schedule revision.
- Results distinguish applied snapshots, revision conflicts, not-found and
  stable non-sensitive rejection codes.

## Trust and transaction boundary

Commands intentionally do not accept tenant, workspace, principal or role
values. The host binds each port instance to an authenticated session and
derives trusted scope from that session. The adapter must authorize every
operation and enforce tenant/workspace predicates in its actual backend query.

The authoritative host owns atomic persistence, revision allocation,
idempotency-key scoping/retention, and audit/outbox writes. An applied result
must only be returned after the transaction commits. A retry with the same
scoped key and same canonical command must return the original outcome; reuse
with a different payload must be rejected. The package does not implement a
distributed lock, transaction, deduplication store or authorization service.

## Deliberate exclusions

No concrete database/API adapter, serialization format, transport DTO,
Gantt write integration, time tracking, working-calendar calculation or
Construction-specific policy is introduced. The M41 calculator remains a
separate pure calculation capability; it is not implicitly invoked by command
execution.

## Validation

Run formatter, analyzer and tests from `ky_project_schedule`. Host adapters
must additionally test authorization-before-query, cross-tenant/workspace
isolation, compare-and-swap revision behavior, transactional outbox coupling,
idempotent replay and failure rollback against their actual persistence
backend.
