# ky_project_schedule_sqlite instructions

- Keep this optional pure-Dart adapter separate from Flutter-coupled ky_project_sqlite.
- Host owns database lifecycle, migrations, authentication, trusted scope, authorization policy, encryption, backup/restore and outbox delivery.
- Construct adapter scope only from authenticated host context.
- Authorize before every SQL statement; use bound parameters and tenant/workspace/project predicates on all aggregate queries and writes.
- Keep codecs and stored outcomes versioned; reject unknown versions and malformed row/payload identity.
- Aggregate snapshot, idempotency outcome, audit and outbox event must commit or roll back together.
- Preserve opaque revision semantics; never parse revisions as numbers.
- The schedule testkit is development-only. Run it against real host persistence/security fixtures before claiming production readiness.
- Do not move host authentication, policy decisions, migration orchestration or outbox publishing into this package.
