# Project Schedule SQLite adapter foundation — M44

## Decision

Create a separate optional `ky_project_schedule_sqlite` adapter boundary.
Do not extend `ky_project_sqlite` into schedule persistence: that package
currently serves Project portfolio reads and carries Flutter-facing
dependencies. Do not add persistence concerns to `ky_project_schedule`.

## Data model

The M44 migration defines four independent records:

| Table | Purpose | Scope / uniqueness |
|---|---|---|
| `alhambra_project_schedule` | Versioned immutable aggregate snapshot | tenant + workspace + project + schedule |
| `alhambra_project_schedule_idempotency` | Original command outcome and fingerprint | tenant + workspace + principal + key |
| `alhambra_project_schedule_audit` | Append-only mutation evidence | generated audit ID; trusted scope columns |
| `alhambra_project_schedule_outbox` | Durable event publication intent | generated outbox ID; pending-delivery index |

Payloads carry explicit schema versions. SQL scope columns remain authoritative
for query predicates; a JSON payload must never be used as a substitute for
scope filtering. The adapter must reject a payload whose embedded aggregate
identity disagrees with its row key.

## Atomic write protocol

A successful mutation is one database transaction containing:
- idempotency reservation or replay lookup;
- schedule revision read and compare-and-swap update;
- audit append;
- outbox append;
- serialized command outcome persistence.

The revision update must include the prior revision in its WHERE predicate and
must affect exactly one row. Zero affected rows means a stale revision conflict.
Concurrent writes must not both commit the same expected revision.

Idempotency key reuse with the same canonical command fingerprint returns the
stored original outcome and produces no second audit/outbox record. Reuse with a
different fingerprint is rejected. Fingerprints must be generated from a
versioned canonical command representation, not Dart's `hashCode`.

## Trust boundary

The adapter is constructed/bound to trusted host scope. No command may set its
own tenant, workspace or principal. The host must authorize before any schedule
lookup; every SQL query and mutation still applies tenant/workspace predicates.
A cross-scope lookup returns the same not-found result as a missing schedule.

## M44 vs follow-up implementation

M44 supplies the schema and binding contract. It intentionally does not pretend
that a schema file alone implements the application ports. The next milestone
must implement:
- payload codecs for all schedule/task/dependency fields and version handling;
- session-bound read and command ports;
- revision-guarded transactional command handlers for all current commands;
- canonical idempotency fingerprinting and stored result replay;
- audit/outbox writes in the same transaction;
- SQLite integration tests plus the M43 shared conformance suite;
- concurrency, scope-isolation, malformed-payload and rollback tests.

The integration must use the host's supported `alhambra_data.Database`
abstraction where compatible, without taking over connection lifecycle or
global migration orchestration.
