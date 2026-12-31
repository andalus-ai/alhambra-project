# M46 — Project Schedule host authorization and side-effect contract tests

## Purpose

Strengthen the M44 host transaction protocol with executable reference tests
for two security and consistency requirements that the M45 adapter did not
exercise: re-authorization on every attempt and atomic audit/outbox intent.

## Authorization ordering

A host must authenticate the request and authorize access to the target
schedule under the current authenticated scope before looking up or disclosing
an idempotency result. Authorization is not cached by idempotency key.

This applies to all outcomes, including:
- exact retries whose original command committed successfully;
- reuse of a key with different canonical content;
- missing resources and revision conflicts.

If access has been revoked since the original commit, the retry returns an
access-denied outcome. It must not disclose whether the key exists, whether the
original command committed, or what revisions it produced. The host must not
treat an idempotency key, command ID or revision as a credential.

The M46 test adapter uses a deliberately simple revocable allow/deny switch and
counts authorization checks. This proves ordering in the reference harness;
it is not an authentication provider or authorization policy engine.

## Atomic side effects

For a successful new command, the host transaction must commit all of the
following as one atomic unit:
1. aggregate mutation and newly allocated revisions;
2. idempotency key and canonical command/result record;
3. audit record intent;
4. outbox event intent.

A retry must return the original result and must not append a second audit
record or outbox event. Any failure before commit must leave all four
unchanged. Event publication happens after commit from the durable outbox;
delivery retries must not repeat the aggregate mutation.

The reference harness records one combined audit/outbox intent per successful
mutation. Its injected failure happens before publication and verifies that
the aggregate, idempotency slot and intent list remain unchanged. This is a
test model, not proof of database transaction behavior or event delivery.

## Failure boundary

- Access denied: no idempotency lookup/replay is exposed and no state changes.
- Idempotency conflict: no mutation or additional intent.
- Revision conflict: no mutation or intent.
- Validation/rejection: no mutation or intent.
- Transaction failure: no aggregate revision, idempotency record, audit intent
  or outbox intent is committed.
- Post-commit event delivery failure: durable outbox remains retryable; do not
  roll back or re-execute the already committed command.

## Scope and limitations

M46 extends only test support under `ky_project_schedule/test/support`. It adds
no production authorization API, database adapter, schema, outbox publisher,
transport contract or Gantt integration. The reference adapter remains
volatile, process-local and single-isolate. Production hosts must enforce these
requirements in their own authenticated transaction boundary.
