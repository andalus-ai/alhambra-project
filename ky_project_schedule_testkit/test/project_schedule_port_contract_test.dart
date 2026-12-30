import 'package:ky_project_schedule_testkit/ky_project_schedule_testkit.dart';
import 'package:test/test.dart';

void main() {
  test('contract suite is publicly available', () {
    expect(defineProjectSchedulePortContractTests, isA<Function>());
  });
}
