import 'package:ky_project_schedule_testkit/ky_project_schedule_testkit.dart';
import 'package:test/test.dart';

import 'support/sqlite_project_schedule_contract_fixture.dart';

void main() {
  defineProjectSchedulePortContractTests(
    adapterName: 'SQLite Project Schedule adapter',
    createFixture: () async => SqliteProjectScheduleContractFixture(),
  );
}
