# ky_project_schedule_sqlite

Optional pure-Dart SQLite adapter for generic Project Schedules.

The adapter provides a versioned aggregate codec, session-bound reads and
transactional command writes. The host owns database lifecycle, migrations,
authentication, trusted scope construction, authorization policy, encryption,
backup/restore and outbox delivery.

Construct `ProjectScheduleSqliteScope` only from authenticated tenant,
workspace and principal context. Read authorization runs before each query.
Command authorization runs before any SQL access; for existing schedules the
authorizer receives the opaque schedule selector in the command. SQL reads and
writes independently constrain tenant/workspace/Project scope.

Apply `migrations/001_project_schedule.sql` through host migration
orchestration, not from a query or command path.

## Command guarantees

`ProjectScheduleSqliteCommandPort` supports schedule creation, task upsert and
removal, and dependency addition and removal. The host injects the authorization
callback, opaque revision factory, ID factory and clock.

Each applied mutation persists the aggregate snapshot, idempotency outcome,
audit record and outbox event inside one `BEGIN IMMEDIATE` transaction.
Idempotency is scoped by tenant/workspace/principal/key; identical replay
returns the original stored result and reuse with a different canonical command
payload is rejected. Expected schedule revisions are checked and writes use a
revision-qualified update.

## Conformance and concurrency

The adapter test suite registers the shared
`ky_project_schedule_testkit` against a real SQLite-backed fixture. It checks
authenticated Project-scope isolation, idempotent replay, conflicting key
reuse, stale revisions and rollback of audit/outbox state on injected failure.
Additional SQLite tests verify tenant/workspace-qualified reads using shadow
rows with identical Project/schedule selectors, and compare-and-swap behavior
using two independent database connections released from a synchronized
authorization barrier.

These tests are local adapter evidence. They do not replace production-host
tests for authorization policy correctness, deployment migration upgrades,
idempotency retention, audit payload requirements, backup/restore, or outbox
publishing/retries. The host remains responsible for those lifecycle concerns.
