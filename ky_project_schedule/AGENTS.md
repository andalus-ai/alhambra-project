# Project Schedule package rules

- Follow the M33 domain design and the M40/M41 decisions in `docs/`.
- Keep this package pure Dart and storage-neutral. Depend only on
  `ky_project_core` unless a separately reviewed contract requires otherwise.
- Reuse `ProjectId` and `ProjectCalendarDate`; do not create parallel Project
  identity or calendar-date types.
- Keep board columns, Scrumboard sprints, Construction semantics and time
  tracking outside the generic schedule aggregate.
- Represent dependencies as multiple directed edges. Reject self-edges,
  duplicates, dangling endpoints and cycles; never collapse them to Gantt's
  single-predecessor model.
- Treat revisions as opaque host concurrency tokens, not authorization.
- Read adapters must enforce authenticated tenant/workspace/principal scope,
  filter before limiting, sort deterministically with task ID as final tie
  breaker, and avoid leaking backend exception details.
- Host owns authorization, transactions, idempotency storage, audit/outbox,
  persistence and transport.
- Do not add database adapters, migrations, legacy imports or Gantt write
  adapters without a separate milestone and verified host transaction boundary.
- Keep public exports deliberate. Add tests for each invariant and report
  formatter/analyzer/test results from CI; never infer validation success.
