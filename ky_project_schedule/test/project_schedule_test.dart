import 'package:test/test.dart';
import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';

ProjectScheduleTask _task(
  String id, {
  String? parentTaskId,
  ProjectScheduleTaskKind kind = ProjectScheduleTaskKind.task,
  ProjectCalendarDate? plannedStart,
  ProjectCalendarDate? plannedFinish,
  int progressBasisPoints = 0,
  Iterable<ProjectScheduleAssigneeReference> assignees = const [],
}) {
  return ProjectScheduleTask(
    id: ProjectScheduleTaskId(id),
    title: 'Task $id',
    revision: ProjectScheduleTaskRevision('revision-$id'),
    parentTaskId:
        parentTaskId == null ? null : ProjectScheduleTaskId(parentTaskId),
    kind: kind,
    plannedStart: plannedStart,
    plannedFinish: plannedFinish,
    progressBasisPoints: progressBasisPoints,
    assigneeReferences: assignees,
  );
}

ProjectSchedule _schedule({
  List<ProjectScheduleTask> tasks = const [],
  List<ProjectScheduleDependency> dependencies = const [],
}) {
  return ProjectSchedule(
    id: ProjectScheduleId('schedule-1'),
    projectId: ProjectId('project-1'),
    revision: ProjectScheduleRevision('revision-1'),
    tasks: tasks,
    dependencies: dependencies,
  );
}

void main() {
  group('ProjectScheduleTask', () {
    test('normalizes title and validates progress bounds', () {
      final task = ProjectScheduleTask(
        id: ProjectScheduleTaskId(' task-1 '),
        title: '  Prepare site  ',
        revision: ProjectScheduleTaskRevision(' rev-1 '),
        progressBasisPoints: 2500,
      );

      expect(task.id.value, 'task-1');
      expect(task.title, 'Prepare site');
      expect(task.revision.value, 'rev-1');
      expect(task.progressBasisPoints, 2500);
      expect(
        () => _task('empty-title').copyWith(),
        throwsUnsupportedError,
      );
    });

    test('rejects empty titles and progress outside basis-point range', () {
      expect(
        () => ProjectScheduleTask(
          id: ProjectScheduleTaskId('task'),
          title: '  ',
          revision: ProjectScheduleTaskRevision('r1'),
        ),
        throwsArgumentError,
      );
      expect(
        () => ProjectScheduleTask(
          id: ProjectScheduleTaskId('task'),
          title: 'Task',
          revision: ProjectScheduleTaskRevision('r1'),
          progressBasisPoints: -1,
        ),
        throwsArgumentError,
      );
      expect(
        () => ProjectScheduleTask(
          id: ProjectScheduleTaskId('task'),
          title: 'Task',
          revision: ProjectScheduleTaskRevision('r1'),
          progressBasisPoints: 10001,
        ),
        throwsArgumentError,
      );
    });

    test('requires complete ordered date pairs', () {
      final start = ProjectCalendarDate(year: 2026, month: 1, day: 2);
      final finish = ProjectCalendarDate(year: 2026, month: 1, day: 1);
      expect(
        () => _task('partial', plannedStart: start),
        throwsArgumentError,
      );
      expect(
        () => _task(
          'reversed',
          plannedStart: start,
          plannedFinish: finish,
        ),
        throwsArgumentError,
      );
    });

    test('requires milestones to have one equal planned date', () {
      final start = ProjectCalendarDate(year: 2026, month: 1, day: 2);
      final next = ProjectCalendarDate(year: 2026, month: 1, day: 3);
      expect(
        () => _task('undated-milestone', kind: ProjectScheduleTaskKind.milestone),
        throwsArgumentError,
      );
      expect(
        () => _task(
          'multi-day-milestone',
          kind: ProjectScheduleTaskKind.milestone,
          plannedStart: start,
          plannedFinish: next,
        ),
        throwsArgumentError,
      );
      expect(
        _task(
          'milestone',
          kind: ProjectScheduleTaskKind.milestone,
          plannedStart: start,
          plannedFinish: start,
        ).plannedStart,
        start,
      );
    });

    test('rejects duplicate assignee references', () {
      final assignee = ProjectScheduleAssigneeReference(
        referenceId: 'principal-1',
        kind: ProjectScheduleAssigneeKind.principal,
      );
      expect(
        () => _task('assigned', assignees: [assignee, assignee]),
        throwsArgumentError,
      );
    });
  });

  group('ProjectSchedule', () {
    test('creates an immutable schedule using canonical Project identity', () {
      final schedule = _schedule(
        tasks: [_task('task-1'), _task('task-2')],
      );

      expect(schedule.projectId, ProjectId('project-1'));
      expect(schedule.tasks, hasLength(2));
      expect(schedule.tasksById, hasLength(2));
      expect(schedule.tasksById[ProjectScheduleTaskId('task-1')]?.title,
          'Task task-1');
      expect(
        () => schedule.tasks.add(_task('task-3')),
        throwsUnsupportedError,
      );
      expect(
        () => schedule.dependencies.add(
          ProjectScheduleDependency(
            predecessorTaskId: ProjectScheduleTaskId('task-1'),
            successorTaskId: ProjectScheduleTaskId('task-2'),
          ),
        ),
        throwsUnsupportedError,
      );
    });

    test('rejects duplicate task identities and missing parents', () {
      expect(
        () => _schedule(tasks: [_task('same'), _task('same')]),
        throwsArgumentError,
      );
      expect(
        () => _schedule(tasks: [_task('child', parentTaskId: 'missing')]),
        throwsArgumentError,
      );
    });

    test('rejects hierarchy cycles', () {
      expect(
        () => _schedule(
          tasks: [
            _task('a', parentTaskId: 'b'),
            _task('b', parentTaskId: 'a'),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('accepts multiple independent dependency edges', () {
      final schedule = _schedule(
        tasks: [_task('a'), _task('b'), _task('c')],
        dependencies: [
          ProjectScheduleDependency(
            predecessorTaskId: ProjectScheduleTaskId('a'),
            successorTaskId: ProjectScheduleTaskId('b'),
          ),
          ProjectScheduleDependency(
            predecessorTaskId: ProjectScheduleTaskId('a'),
            successorTaskId: ProjectScheduleTaskId('c'),
          ),
        ],
      );

      expect(schedule.dependencies, hasLength(2));
    });

    test('rejects dangling, duplicate and cyclic dependency edges', () {
      final aToB = ProjectScheduleDependency(
        predecessorTaskId: ProjectScheduleTaskId('a'),
        successorTaskId: ProjectScheduleTaskId('b'),
      );
      expect(
        () => _schedule(
          tasks: [_task('a')],
          dependencies: [aToB],
        ),
        throwsArgumentError,
      );
      expect(
        () => _schedule(
          tasks: [_task('a'), _task('b')],
          dependencies: [aToB, aToB],
        ),
        throwsArgumentError,
      );
      expect(
        () => _schedule(
          tasks: [_task('a'), _task('b')],
          dependencies: [
            aToB,
            ProjectScheduleDependency(
              predecessorTaskId: ProjectScheduleTaskId('b'),
              successorTaskId: ProjectScheduleTaskId('a'),
            ),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('normalizes optional schedule labels and calendar references', () {
      final schedule = ProjectSchedule(
        id: ProjectScheduleId('schedule'),
        projectId: ProjectId('project'),
        revision: ProjectScheduleRevision('revision'),
        name: '  Baseline  ',
        calendarId: '  calendar-main  ',
      );
      expect(schedule.name, 'Baseline');
      expect(schedule.calendarId, 'calendar-main');
    });
  });
}
