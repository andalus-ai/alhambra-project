# ky_project_schedule

Pure-Dart domain, read-contract and command-contract foundation for generic Project schedules.

## Ownership

This package owns the generic schedule aggregate and its invariants, plus
storage-neutral read projections, bounded queries and typed command contracts:

- schedule/task identity and opaque host revision tokens;
- task content, task/milestone kind, planned Project-calendar dates;
- lifecycle status, integer progress basis points and planning priority;
- opaque references to externally owned principals/resources;
- multi-edge finish-to-start dependencies and optional task hierarchy;
- immutable schedule/task read projections and bounded task filters;
- explicit read outcomes and a storage-neutral read port;
- typed schedule mutation commands, optimistic concurrency outcomes,
  idempotency identity and a storage-neutral command port;
- deterministic versioned canonical command representation;
- a separate host-authenticated command execution context;
- an optional authorization decorator that checks permission before delegation.

It does not own Project portfolio/governance, Scrumboard boards or sprints,
Construction execution semantics, time tracking, identity records, persistence,
transport, audit/outbox, or Gantt presentation.

## Dependencies

The package depends only on `ky_project_core` for canonical `ProjectId` and
`ProjectCalendarDate`. It has no Flutter, Riverpod, Gantt, database, networking
or server dependency.

## Milestones

- M40: immutable domain values and aggregate invariant validation.
- M41: immutable read projections, bounded filters, deterministic ordering
  requirements, explicit read outcomes and the storage-neutral read port.
- M42: typed task/dependency mutation commands, opaque optimistic revisions,
  idempotency identity, explicit command outcomes and command port.
- M43: versioned deterministic canonical command representation.
- M44: authenticated execution context and atomic host transaction protocol.
- M45: test-only in-memory reference executor and command-contract tests.
- M46: authorization decorator and tests proving authorization precedes
  delegation on every invocation.

M45's reference adapter lives under `test/support`, is not part of the public
API, and supports task-progress commands only. It is volatile and
single-isolate; it does not establish production ACID or distributed
concurrency guarantees.

## Host contract rules

Read and command adapters must enforce authenticated tenant/workspace/principal
scope independently of caller-supplied identifiers. Read adapters filter
before limiting and sort deterministically with task ID as the final tie-breaker.

The M46 `AuthorizedProjectScheduleCommandPort` decorator invokes a host-owned
`ProjectScheduleCommandAuthorizer` on every command attempt before calling
the underlying port. This includes retries: a caller whose permission has
been revoked must not receive a cached idempotent result. A false authorization
result returns `accessDenied`; an authorization exception propagates and the
underlying port is not called. Hosts may use an equivalent gate when they need
framework-specific integration.

The decorator is not a resource repository or transaction manager. The
underlying adapter must still verify resource scope and atomically commit the
revision check, idempotency record, aggregate mutation and audit/outbox intent.
Same-key/same-command retries return the original committed outcome only after
current authorization succeeds; reuse with different content returns an
idempotency conflict. Concurrent same-key calls must serialize and re-read the
committed slot after uniqueness conflicts. Revisions and idempotency keys are
never authorization credentials.

Canonical format v1 excludes command ID and idempotency key from semantic
content. Hosts choose their own digest/index strategy. Any canonical field,
encoding, ordering or enum-name change requires a new format version and a
host compatibility plan.

## Validation

From this directory:

```sh
dart pub get
dart format --output=none --set-exit-if-changed lib test
dart analyze
dart test
```
