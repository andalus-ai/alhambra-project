import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';
import 'package:test/test.dart';

void main() {
  ProjectScheduleTask task(
    String id, {
    ProjectScheduleTaskStatus status = ProjectScheduleTaskStatus.notStarted,
    ProjectScheduleTaskPriority priority = ProjectScheduleTaskPriority.normal,
    ProjectScheduleTaskKind kind = ProjectScheduleTaskKind.task,
    int progress = 0,
  }) {
    return ProjectScheduleTask(
      id: ProjectScheduleTaskId(id),
      title: 'Task $id',
      revision: ProjectScheduleTaskRevision('task-rev-$id'),
      status: status,
      priority: priority,
      kind: kind,
      progressBasisPoints: progress,
    );
  }

  ProjectSchedule schedule(List<ProjectScheduleTask> tasks) {
    return ProjectSchedule(
      id: ProjectScheduleId('schedule-1'),
      projectId: ProjectId('project-1'),
      revision: ProjectScheduleRevision('schedule-rev-1'),
      tasks: tasks,
    );
  }

  group('ProjectScheduleSummary', () {
    test('projects stable aggregate metadata and status counts', () {
      final summary = ProjectScheduleSummary.fromSchedule(schedule([
        task('a'),
        task('b', status: ProjectScheduleTaskStatus.completed, progress: 10000),
        task('c', status: ProjectScheduleTaskStatus.blocked),
      ]));

      expect(summary.taskCount, 3);
      expect(summary.completedTaskCount, 1);
      expect(summary.blockedTaskCount, 1);
      expect(summary.projectId, ProjectId('project-1'));
    });
  });

  group('ProjectScheduleTaskSummary', () {
    test('copies assignee references into an immutable projection', () {
      final assignee = ProjectScheduleAssigneeReference(
        referenceId: 'principal-1',
        kind: ProjectScheduleAssigneeKind.principal,
      );
      final summary = ProjectScheduleTaskSummary.fromTask(
        ProjectScheduleTask(
          id: ProjectScheduleTaskId('task-1'),
          title: 'Prepare site',
          revision: ProjectScheduleTaskRevision('task-rev-1'),
          assigneeReferences: [assignee],
        ),
      );

      expect(summary.assigneeReferences, [assignee]);
      expect(
        () => summary.assigneeReferences.add(assignee),
        throwsUnsupportedError,
      );
    });
  });

  group('ProjectScheduleTaskQuery', () {
    test('normalizes text and copies filter sets', () {
      final statuses = <ProjectScheduleTaskStatus>{
        ProjectScheduleTaskStatus.blocked,
      };
      final query = ProjectScheduleTaskQuery(
        projectId: ProjectId('project-1'),
        scheduleId: ProjectScheduleId('schedule-1'),
        statuses: statuses,
        titleContains: '  SITE ',
      );
      statuses.clear();

      expect(query.statuses, {ProjectScheduleTaskStatus.blocked});
      expect(query.titleContains, 'site');
      expect(query.limit, 50);
      expect(() => query.statuses.clear(), throwsUnsupportedError);
    });

    test('rejects unbounded and zero result limits', () {
      expect(
        () => ProjectScheduleTaskQuery(
          projectId: ProjectId('p'),
          scheduleId: ProjectScheduleId('s'),
          limit: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ProjectScheduleTaskQuery(
          projectId: ProjectId('p'),
          scheduleId: ProjectScheduleId('s'),
          limit: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('ProjectScheduleReadResult', () {
    test('represents found, missing and failed outcomes explicitly', () {
      final found = ProjectScheduleReadFound<int>(0);
      final missing = ProjectScheduleReadNotFound<int>();
      final failed = ProjectScheduleReadFailed<int>(
        ProjectScheduleReadFailureCode.unavailable,
      );

      expect(found.value, 0);
      expect(missing, isA<ProjectScheduleReadResult<int>>());
      expect(failed.code, ProjectScheduleReadFailureCode.unavailable);
    });
  });
}
