# ky_project_schedule_sqlite instructions

- Keep this optional pure-Dart adapter separate from Flutter-coupled ky_project_sqlite.
- Host owns database lifecycle, migrations, authentication, trusted scope, authorization, encryption and backup/restore.
- Construct adapter scope only from authenticated host context.
- Authorize before every query and apply tenant/workspace/project predicates in SQL.
- Use bound SQL parameters only; validate row identity against decoded payload.
- Keep codecs versioned and reject unknown versions or malformed data.
- Do not add command writes until revision compare-and-swap, idempotency, audit and outbox are committed in one transaction.
- Do not claim production mutation guarantees before real SQLite integration and conformance tests pass.
- The schedule testkit is development-only.
