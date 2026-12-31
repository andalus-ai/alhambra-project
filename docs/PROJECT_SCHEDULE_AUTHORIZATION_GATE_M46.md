# M46 — Project Schedule authorization-before-replay gate

## Decision

Add an optional storage-neutral decorator, `AuthorizedProjectScheduleCommandPort`,
around the host's command port. The decorator invokes the host-provided
`ProjectScheduleCommandAuthorizer` for every attempt before delegating.

## Security invariant

Authorization must precede idempotency lookup, including for exact retries.
An idempotency key is not a capability or authorization token. If permission
has been revoked since the original command, the retry must not reveal whether
a committed key exists or return its cached result.

The decorator returns the stable `accessDenied` rejection when authorization
returns false. If authorization itself throws (for example, the host policy
service is unavailable), the exception propagates and the inner command port
is not invoked. This is fail-closed with respect to command execution.

## Responsibility split

- Host authentication middleware creates the trusted execution context.
- Host authorizer evaluates current permission for the context and command.
- The decorator enforces authorization-before-delegation ordering.
- The inner host adapter still resolves resources within authorized scope,
  protects against time-of-check/time-of-use changes as appropriate, performs
  idempotency and revision checks, and atomically commits aggregate mutation
  with audit/outbox intent.
- The host remains responsible for policy caching, policy consistency,
  transaction isolation and audit/outbox persistence.

The decorator is optional; framework-specific hosts may implement the same
ordering in their own application boundary. It is not a database adapter and
does not claim to eliminate all authorization TOCTOU risks.

## Tests

Tests verify that:
- authorization is invoked for each attempt, not only the first command;
- a denied retry does not reach the inner port, so it cannot replay there;
- an authorization exception also prevents delegation;
- an authorized command is delegated normally.

## Deferred

No identity model, policy language, database schema, production authorization
provider, audit/outbox store, transport, or Gantt integration is introduced.
