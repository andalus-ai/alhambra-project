# Project Schedule package rules

- Follow the M33 domain design and M40–M46 decisions in `docs/`.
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
- Read adapters enforce authenticated host scope, filter before limiting and
  sort deterministically with task ID as final tie-breaker.
- Command execution receives a trusted host-authenticated context separately
  from the typed command. Never deserialize that context from request payloads.
- Use `AuthorizedProjectScheduleCommandPort` or an equivalent host-enforced
  gate so current authorization is evaluated before every delegate call,
  including exact idempotent retries. A denied or failed authorization must
  never reach idempotency lookup or disclose replay outcomes.
- Host command adapters must still enforce resource scope and atomically commit
  idempotency, revision checks, aggregate changes and audit/outbox intent.
- Serialize concurrent requests on the authenticated-scope/idempotency-key
  pair; re-read and compare canonical content after uniqueness conflicts.
- Canonical command format changes require an explicit version change and a
  host compatibility plan. Command and idempotency IDs identify attempts and
  are excluded from semantic command canonicalization.
- Keep the M45 reference executor under test support. It is volatile,
  single-isolate and deliberately incomplete; never expose it as a production
  adapter or use it as evidence of database ACID/distributed locking.
- Never treat command IDs, idempotency keys or revisions as authorization.
- Do not add database adapters, migrations, legacy imports or Gantt write
  adapters without a separate milestone and verified host transaction boundary.
- Keep public exports deliberate. Add tests for each invariant and report
  formatter/analyzer/test results from CI; never infer validation success.
