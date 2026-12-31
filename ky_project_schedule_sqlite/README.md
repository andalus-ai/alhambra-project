# ky_project_schedule_sqlite

Optional pure-Dart SQLite adapter for generic Project Schedules.

M45 provides a versioned aggregate JSON codec and an authorized, session-bound
read port. The host owns database lifecycle and migrations, and constructs
ProjectScheduleSqliteScope from authenticated tenant/workspace/principal
identity. Authorization runs before each query; SQL independently constrains
tenant, workspace and Project. Denied reads return not-found-shaped results.

Apply migrations/001_project_schedule.sql through host migration
orchestration. Do not run migrations in a query path.

This release is read-only. Transactional command writes, idempotency,
revision compare-and-swap, audit/outbox atomicity and write conformance are
not yet implemented; do not use this package as a mutation adapter.
