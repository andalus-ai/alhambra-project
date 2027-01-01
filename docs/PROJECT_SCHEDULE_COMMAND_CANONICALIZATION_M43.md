# M43 — Project Schedule canonical command representation

## Outcome

Define a deterministic, versioned representation of every M42 typed command.
This gives host adapters a shared semantic input for idempotency comparison
without selecting a cryptographic hash, persistence schema or database.

## Canonical format v1

`ProjectScheduleCommandCanonicalizer.canonicalize` emits compact JSON with
an explicit field insertion order. Every representation includes:

- `formatVersion` (`1`);
- `projectId` and `scheduleId`;
- `expectedScheduleRevision`;
- a stable command `type` and all command-specific semantic fields.

Task mutations include `taskId` and `expectedTaskRevision`. Dates use
canonical `YYYY-MM-DD` strings or JSON null. Enum values use their Dart
identifier names. Dependency endpoints are encoded in predecessor/successor
order.

`commandId` and `idempotencyKey` are intentionally excluded. They
identify the submitted attempt and retry slot, not the semantic command. This
allows a retry with a new attempt ID to compare equal when its actual command
content is unchanged.

The format is a compatibility contract. Changing field names, enum spellings,
date encoding, field semantics or ordering requires an explicit format-version
change and migration/dual-read plan in the host adapter. The canonical string
is not itself a digest or authorization token.

## Host execution requirements

Hosts remain responsible for authenticated scope, key scoping, digest/index
selection, transaction isolation, concurrency control and durable storage.
They must compare the canonical representation under the same authenticated
scope and command boundary. A same-key/same-canonical-command retry returns
the original committed result; same-key/different-canonical-command reuse
returns an idempotency conflict.

Revision comparison, idempotency reservation, aggregate mutation and
transactional audit/outbox intent still require one atomic host transaction.
This milestone does not claim to implement that transaction.

## Explicitly deferred

- Cryptographic hash/digest selection and key rotation.
- Concrete command handler, transaction runner or persistence adapter.
- Tenant/workspace/principal context model.
- Database uniqueness constraints, locking and isolation policy.
- Audit/outbox implementation, delivery and transport serialization.
- Gantt write integration or legacy migration.

## Validation

Focused package tests cover deterministic encoding, attempt-identity
exclusion, semantic/revision sensitivity, date encoding and each command
variant. GitHub Actions remains the validation authority; local Dart/Flutter
SDK availability must be reported accurately.
