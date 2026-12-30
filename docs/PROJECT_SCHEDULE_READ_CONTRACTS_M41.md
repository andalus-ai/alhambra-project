# M41 — Project Schedule read contracts

## Outcome

Add immutable read projections, bounded task filters, deterministic ordering
requirements, explicit read outcomes and a storage-neutral read port to
`ky_project_schedule`.

## Contracts

- `ProjectScheduleSummary` exposes schedule identity/revision and derived
  task, completed and blocked counts.
- `ProjectScheduleTaskSummary` exposes task planning fields without exposing
  mutable collections.
- `ProjectScheduleTaskQuery` filters by status, priority, kind, assignee
  reference and normalized title substring. Empty filter sets mean no filter.
- Result limits are bounded to 1–100 (default 50); adapters filter before
  limiting.
- Sorting supports ID, title, status and priority. Adapters must use task ID
  as the stable final tie-breaker and apply direction consistently.
- `ProjectScheduleReadResult` distinguishes found (including an empty task
  list), not found in authorized scope, and stable non-sensitive failures.
- `ProjectScheduleReadPort` defines schedule-summary and task-list reads.

## Host boundary

The port is a contract, not an authorization mechanism. Every adapter must
enforce authenticated tenant/workspace/principal scope independently of
caller-supplied Project or schedule IDs. A not-found result must not disclose
whether a schedule exists outside that authorized scope. Backend exceptions
must be mapped to stable failure codes and must not escape through this port.

No persistence adapter, transport, pagination cursor, command handling,
idempotency, audit/outbox or Gantt integration is introduced. Pagination is
deferred until a concrete consumer requires it.

## Validation

Focused tests cover immutable projections and filters, bounded limits,
normalization, and explicit outcome types. The package workflow runs formatter,
analyzer and tests; this environment has no local Dart SDK, so CI remains the
validation authority.
