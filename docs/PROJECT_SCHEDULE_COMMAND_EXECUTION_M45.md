# M45 — Project Schedule reference command executor

## Decision

Add a narrow, test-only in-memory implementation of `ProjectScheduleCommandPort` to exercise the M42–M44 command contract. The reference adapter supports task-progress commands and is not exported from the package's public library.

## Invariants exercised

- A committed exact retry returns the original revisions with `replayed=true`, even after the aggregate revision advances.
- Reusing a scoped idempotency key for different canonical content conflicts.
- New commands with stale schedule or task revisions do not mutate state.
- A simulated commit failure publishes neither the new aggregate nor the idempotency record; retrying the same key can then commit.
- Idempotency namespaces are isolated by authenticated-scope object identity.
- Concurrent duplicate submissions in one Dart isolate yield one mutation and one replay.

## Explicit limitations

This adapter uses volatile process-local memory and synchronous single-isolate publication. It does not prove database ACID behavior, cross-isolate or cross-process serialization, durable uniqueness, distributed locking, host authorization, audit/outbox persistence or event delivery. Production hosts must implement those guarantees behind their own transaction boundary.

The adapter is test support only: it is not exported as a production API and intentionally handles only `SetProjectScheduleTaskProgress`.
