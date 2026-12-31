# ky_project_schedule_sqlite instructions

- Keep this an optional persistence adapter; never add SQLite dependencies to
  `ky_project_schedule` or `ky_project_core`.
- Keep it separate from the Flutter-coupled `ky_project_sqlite` portfolio adapter.
- The host owns database lifecycle, migration orchestration, authorization,
  trusted tenant/workspace/principal context, encryption and backup/restore.
- Authorize before querying schedule data; scope every SQL read and mutation by
  tenant, workspace, project and schedule as applicable.
- Use bound SQL parameters only.
- Persist schedule snapshot, idempotency outcome, audit and outbox atomically.
- Use revision compare-and-swap; never silently overwrite a stale revision.
- Idempotency keys are scoped to trusted tenant/workspace/principal context;
  persist a canonical command fingerprint and original result.
- Never publish outbox messages before transaction commit.
- Treat malformed persisted payloads as errors, not empty schedules.
- Do not claim authorization, RLS, encryption, delivery guarantees or durability
  beyond the evidence supplied by the host integration tests.
- The shared schedule testkit is development-only.
