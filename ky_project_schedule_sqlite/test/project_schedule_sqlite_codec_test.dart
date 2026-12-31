import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';
import 'package:ky_project_schedule_sqlite/ky_project_schedule_sqlite.dart';
import 'package:test/test.dart';

void main() {
  const codec = ProjectScheduleSqliteCodec();

  test('round trips schedule, task, calendar dates and assignee references', () {
    final schedule = ProjectSchedule(
      id: ProjectScheduleId('schedule-1'),
      projectId: ProjectId('project-1'),
      revision: ProjectScheduleRevision('3'),
      name: 'Baseline',
      tasks: [
        ProjectScheduleTask(
          id: ProjectScheduleTaskId('task-1'),
          title: 'Design',
          revision: ProjectScheduleTaskRevision('2'),
          plannedStart: ProjectCalendarDate.parse('2026-01-02'),
          plannedFinish: ProjectCalendarDate.parse('2026-01-05'),
          status: ProjectScheduleTaskStatus.inProgress,
          progressBasisPoints: 2500,
          assigneeReferences: [
            ProjectScheduleAssigneeReference(
              referenceId: 'principal-1',
              kind: ProjectScheduleAssigneeKind.principal,
            ),
          ],
        ),
      ],
    );
    final restored = codec.decode(codec.encode(schedule));
    expect(restored.id, schedule.id);
    expect(restored.projectId, schedule.projectId);
    expect(restored.revision, schedule.revision);
    expect(restored.tasks.single.plannedStart, schedule.tasks.single.plannedStart);
    expect(restored.tasks.single.assigneeReferences, schedule.tasks.single.assigneeReferences);
  });

  test('rejects unsupported payload versions', () {
    expect(() => codec.decode('{"version":99}'), throwsFormatException);
  });
}
