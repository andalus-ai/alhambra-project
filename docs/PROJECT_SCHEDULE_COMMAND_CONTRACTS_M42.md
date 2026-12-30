# M42 — Project Schedule command contracts

## Outcome

Add typed, storage-neutral command contracts for core schedule mutations,
optimistic concurrency outcomes and idempotent retry semantics. This is a
contract milestone; it does not execute or persist mutations.

## Typed commands

- Set task progress using integer basis points.
- Set task lifecycle status independently of board columns.
- Set or clear the planned date pair.
- Add/remove an exact finish-to-start dependency edge.

Every command carries a command ID, idempotency key, canonical Project and
schedule identifiers, expected schedule revision, and (for task mutations)
expected task revision. Revisions remain opaque host-issued concurrency tokens.

## Outcomes

- Applied, including the resulting schedule/task revision and replay marker.
- Not found within the caller's authorized scope.
- Revision conflict with expected/actual opaque revisions.
- Idempotency conflict when a scoped key is reused for different canonical
  command content.
- Rejected for semantic invalidity.
- Failed with a stable non-sensitive failure category.

## Host transaction and security boundary

The command port is not an authorization mechanism. The host must derive
tenant/workspace/principal scope from authenticated context. It must not trust
command identifiers or idempotency keys for authorization.

The host must canonicalize the typed command deterministically and scope
idempotency records to the authenticated tenant/workspace and command
boundary. Same-key/same-command retries return the original committed
outcome; same-key/different-command reuse returns an idempotency conflict.

Revision comparison, idempotency reservation, aggregate mutation, and
transactional audit/outbox intent must be committed atomically. A failed
transaction must not leave a consumed idempotency key or partial aggregate
change. This package deliberately does not define database locking, isolation
level, event delivery, actor identity or persistence schema.

## Explicitly deferred

- Command handlers and concrete persistence adapters.
- Transport DTOs, wire serialization and API versioning.
- Idempotency hashing algorithm and storage schema.
- Audit/outbox implementation and delivery.
- Schedule/task creation and deletion, hierarchy editing, and bulk operations.
- Gantt write adapter or legacy data migration.

## Validation

Focused tests cover command identity normalization, typed payload invariants,
expected revisions and explicit result variants. The package workflow runs
formatting, analysis and tests; CI is the validation authority because no
local Dart SDK is available in the implementation environment.
