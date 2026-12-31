# M44 — Project Schedule authenticated command execution boundary

## Outcome

Make authenticated host scope an explicit, separate input to command execution,
and specify the atomic concurrency/idempotency protocol expected from host
implementations. The package remains pure Dart and selects no database or
authentication framework.

## Execution context

`ProjectScheduleCommandExecutionContext` carries a host-owned
`ProjectScheduleAuthenticatedScope` marker. Hosts implement the marker using
their own authenticated tenant/workspace/principal context. The package does
not duplicate those identity models.

The context is created only after authentication middleware has resolved
caller scope. It must never be deserialized from an untrusted request body.
Command identifiers remain resource selectors, not proof of identity or
authorization. The adapter authorizes the requested project and schedule
under this context before exposing resource existence or mutation outcomes.

## Required atomic protocol

Within one transaction or equivalent atomic unit, the host must:

1. Resolve and authorize the project/schedule under authenticated scope.
2. Resolve the idempotency slot scoped by authenticated scope, command
   boundary/version and idempotency key.
3. If a committed slot exists, compare canonical command content. Equal
   content returns the original committed result as a replay; different
   content returns an idempotency conflict. This check precedes revision
   validation so an exact retry remains a replay after revisions advance.
4. For a new slot, validate expected schedule and (where applicable) task
   revisions.
5. Validate the requested transition against the authoritative aggregate,
   including dependency graph and milestone invariants.
6. Apply the mutation, allocate new opaque revisions, record canonical command
   and committed result, and append audit/outbox intent.
7. Commit all effects atomically. Rollback leaves no consumed key, revision
   advance, aggregate mutation or audit/outbox intent.

Concurrent requests using the same scoped key must serialize. A database may
use a unique constraint plus retry/read-after-conflict, serializable isolation,
or an equivalent mechanism. The losing request re-reads the committed slot
and applies the same canonical-content comparison; it must not execute the
mutation twice.

Different idempotency keys do not bypass optimistic concurrency: only one
command based on a given schedule/task revision may win. A later command with
a stale expected revision receives a revision conflict. Never hold an
idempotency reservation outside the transaction that commits the mutation.

## API boundary

`ProjectScheduleCommandPort.execute` now requires both the trusted execution
context and typed command. The context is excluded from canonical command
content; authenticated scope instead participates in the host's authorization
decision and idempotency-key namespace.

## Explicitly deferred

- Concrete authentication adapters or tenant/workspace/principal types.
- Database transaction runner, locking, isolation settings and schema.
- Cryptographic digest selection and key rotation.
- Audit/outbox persistence and event delivery.
- Transport DTOs, wire serialization and network retry policy.
- Production command handler or Gantt write integration.

## Validation

Focused tests verify that the host context is a separate required execution
argument and is independent of canonical command content. Package CI must run
formatting, analysis and tests; no local SDK result is claimed unless actually
executed.
