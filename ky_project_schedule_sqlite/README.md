# ky_project_schedule_sqlite

Planned optional SQLite adapter for the generic Project Schedule capability.

This package is deliberately separate from `ky_project_sqlite`, which currently
adapts Project portfolio reads and is Flutter-coupled. Schedule persistence must
not introduce Flutter into the pure-Dart schedule capability.

## M44 scope

M44 establishes the versioned relational schema and the adapter's transaction
and trust-boundary contract. It does **not** claim to provide a runnable
`ProjectScheduleReadPort` or `ProjectScheduleCommandPort` implementation.
That implementation follows only after the schema and transaction invariants
are reviewed and exercised by adapter integration tests.

## Ownership and composition

- The host opens, configures, migrates, backs up and closes the database.
- The host authenticates the caller and supplies trusted tenant, workspace and
  principal scope to an adapter instance.
- The adapter must authorize each operation before issuing schedule queries.
- Every read, update and delete includes tenant and workspace predicates in SQL.
- The schedule domain remains storage-neutral and owns no SQL or JSON codec.
- The testkit remains a development-only dependency.

## Schema

See [migration 001](migrations/001_project_schedule.sql). The schema separates
schedule snapshots, idempotency outcomes, audit records and outbox messages.
All four participate in the same host-managed database transaction for a
successful mutation.

The migration is adapter-owned and versioned. It must be invoked by host
migration orchestration, not run implicitly on every query.

## Required command transaction

1. Resolve trusted scope from the authenticated host session; never from command
   fields or caller-provided identity.
2. Authorize the operation before schedule data is read.
3. Reserve the idempotency key under tenant/workspace/principal scope. A matching
   fingerprint replays the stored outcome; a different fingerprint is rejected.
4. Read the current schedule using the full tenant/workspace/project/schedule key.
5. Compare the expected revision and apply domain validation.
6. Persist the new snapshot with a revision-guarded update (compare-and-swap).
7. Append the audit record and outbox message.
8. Persist the idempotent command outcome.
9. Commit all writes atomically.

A failure at any step before commit must roll back the snapshot, idempotency
reservation, audit record and outbox message together. The adapter must not
publish an outbox event before commit.

## Important non-goals

This adapter does not provide authentication, authorization policy, row-level
security against direct file access, encryption-at-rest, distributed locking,
cross-device synchronization or outbox delivery. The host owns those concerns.
A local SQLite file is not a security boundary against an actor who can modify
the file directly.

## Validation status

M44 contains the schema and implementation contract only. No runtime adapter
or conformance-test result is claimed in this milestone.
