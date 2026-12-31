# Project Schedule SQLite read adapter — M45

M45 adds a pure-Dart SQLite package with a versioned aggregate snapshot codec and a session-bound read port. The host owns database lifecycle and migration orchestration.

## Delivered
- Versioned schedule/task/dependency JSON codec, including timezone-free calendar dates and assignee references.
- Trusted tenant/workspace/principal scope supplied by the host.
- Authorization callback executed before every query.
- SQL predicates for tenant, workspace and Project on every read.
- Row/payload identity and schema-version validation.
- Unit and in-memory SQLite tests for codec round-trip, scope isolation and authorization denial.

## Security boundary
Scope is not authentication. The host constructs it from authenticated identity and supplies a policy that authorizes the principal for the Project. Denied reads return null/empty results, avoiding disclosure of cross-scope existence. SQLite file access remains controlled by the host deployment.

## Remaining work
M45 is read-only. M46 must implement transactional commands, canonical idempotency fingerprints, revision compare-and-swap, audit/outbox atomicity and real write-conformance tests. No mutation guarantees are claimed in this milestone.
