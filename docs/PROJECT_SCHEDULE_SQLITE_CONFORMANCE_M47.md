# Project Schedule SQLite conformance — M47

## Purpose

M47 connects the reusable M43 conformance suite to the actual SQLite read and
command ports, then adds storage-partition and multi-connection regression
coverage.

## Shared adapter fixture

`SqliteProjectScheduleContractFixture` uses SQLite tables matching the
adapter's persisted schema and constructs real `ProjectScheduleSqliteReadPort`
and `ProjectScheduleSqliteCommandPort` instances. The shared testkit is
registered from `project_schedule_sqlite_conformance_test.dart`.

The fixture verifies:
- Authenticated Project-scope read isolation.
- Original applied result/revision returned on idempotent replay.
- Different command payload under the same idempotency key rejected.
- Stale expected revision returns conflict.
- Injected outbox failure rolls back the aggregate, audit, outbox and
  idempotency reservation, allowing the same command to retry.

The fixture uses in-memory SQLite for deterministic package-level tests. It is
not a production-host security certification.

## Storage scope regression

The read-port test now inserts shadow records with the same Project and
schedule identifiers under a different tenant and a different workspace. Each
authenticated scope resolves only its own revision, exercising both predicates
independently rather than changing tenant and workspace simultaneously.

## Multi-connection compare-and-swap

A file-backed SQLite test opens two independent connections to the same
database. Both writers pass an authorization barrier with the same expected
revision and then attempt distinct task updates. SQLite's immediate write
transaction serializes the writers; exactly one mutation is applied and the
other receives a conflict. The test verifies one resulting task and matching
audit/outbox records.

## CI

The existing `project-schedule-sqlite` job runs all adapter tests, including
the shared conformance suite and multi-connection test, after dependency
resolution, formatting and static analysis. GitHub Actions remains the source
of truth for execution status.
