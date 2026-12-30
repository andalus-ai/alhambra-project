# ky_project_schedule_testkit

Reusable conformance suite for adapters implementing
`ProjectScheduleReadPort` and `ProjectScheduleCommandPort`.

## Usage

Add this package as a development-only path dependency in an adapter package.
Implement `ProjectSchedulePortContractFixture` using the adapter's real
authenticated session, persistence backend and transactional audit/outbox.
Register the shared suite from the adapter's test entry point:

```dart
import 'package:ky_project_schedule_testkit/ky_project_schedule_testkit.dart';
import 'package:test/test.dart';

void main() {
  defineProjectSchedulePortContractTests(
    adapterName: 'Numou Project Schedule adapter',
    createFixture: () async => NumouScheduleContractFixture(),
  );
}
```

The fixture creates isolated state for each test and supplies deterministic
commands for idempotency replay, conflicting key reuse, stale revisions and
a mutation that writes an audit/outbox record.

## Guarantees exercised

- Reads do not leak schedules across authenticated Project scopes.
- An identical retry returns the original committed schedule revision.
- Reusing an idempotency key with a different payload is rejected.
- Stale expected revisions return a conflict.
- Failed transactions do not leave partial audit/outbox records or consume the
  idempotency key; a retry can commit exactly once.

## Adapter-specific tests still required

This suite does not replace security or database integration tests. Each host
must additionally verify authorization-before-query, tenant/workspace predicate
enforcement at the persistence layer, concurrent compare-and-swap behavior,
idempotency key scoping/retention, audit payload integrity, outbox delivery
semantics and failure injection at every transactional boundary.

## Validation

Run `dart pub get`, `dart format --output=none --set-exit-if-changed lib test`,
`dart analyze` and `dart test` from this directory.
