# Project Schedule conformance test kit — M43

## Decision

Keep host persistence/security implementations outside the generic schedule
capability. Provide a separate development/test package,
`ky_project_schedule_testkit`, that adapter repositories can depend on only
for tests.

## Covered semantics

The reusable suite exercises authenticated Project-scope read isolation,
idempotent replay, conflicting idempotency-key reuse, stale revision conflict,
and atomicity between command state and committed audit/outbox records.

Fixtures must use the adapter's real host boundary. A mock-only fixture tests
the fixture but does not provide production adapter evidence.

## Not covered by the shared suite

The kit cannot prove authorization-before-query or database predicate
enforcement without adapter-specific instrumentation. Adapters must add tests
for concurrent compare-and-swap, tenant/workspace isolation at the storage
layer, idempotency retention/scoping, audit payload integrity and outbox
delivery/retry semantics.

## Dependency direction

`ky_project_schedule_testkit` depends on the public schedule/core contracts
and the Dart test package. Runtime applications must not depend on this
package. The schedule domain remains storage-neutral and does not import the
test kit.
