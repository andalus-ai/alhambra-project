# Project Schedule SQLite command adapter — M46

## Scope

M46 adds a SQLite-backed `ProjectScheduleCommandPort` to the optional pure-Dart
adapter. It implements all five application commands: create schedule, put
task, remove task, add dependency and remove dependency.

## Trust boundary

The host constructs the adapter with authenticated
`ProjectScheduleSqliteScope`, an authorization callback, opaque revision
factory, identifier factory and clock. The callback runs before the adapter
executes SQL. For existing schedules, the command contains only the opaque
schedule selector; the host authorization policy must authorize that selector
using its trusted resource mapping.

The adapter does not accept tenant, workspace or principal identity from the
command payload.

## Atomic mutation protocol

For each command, the adapter:
1. Authorizes the command before database access.
2. Resolves the schedule within tenant/workspace scope.
3. Opens `BEGIN IMMEDIATE` and checks the idempotency record scoped to
   tenant/workspace/principal/key.
4. Replays the original versioned outcome for an identical canonical command
   payload; rejects key reuse with a different payload.
5. Loads and validates the aggregate, checks expected opaque revision, and
   applies the domain mutation.
6. Writes the schedule snapshot with a revision-qualified update, then writes
   audit, outbox and idempotency outcome in the same transaction.
7. Commits once; any thrown persistence error rolls back all writes.

The adapter stores the full canonical command JSON as the fingerprint. This
avoids an extra cryptographic dependency, but deployments with stricter storage
limits may replace it with a collision-resistant digest in a future schema
version.

## Validation status and remaining host evidence

The new tests cover authorization denial, create/replay, conflicting key reuse,
and stale revision behavior against in-memory SQLite. The package also depends
on the shared adapter testkit for host conformance work. This does not replace
production-host tests for authorization policy correctness, concurrent
multi-connection writers, migration upgrade paths, retention/cleanup, audit
payload requirements, or outbox delivery/retry. CI is the source of truth for
formatting, analysis and test status.
