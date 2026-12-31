import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';
import 'package:test/test.dart';

void main() {
  final fixture = _Fixture();

  ProjectScheduleCommand progressCommand({
    String commandId = 'command-a',
    String idempotencyKey = 'key-a',
    String scheduleRevision = 'schedule-r1',
    String taskRevision = 'task-r1',
    int progress = 4200,
  }) =>
      SetProjectScheduleTaskProgress(
        commandId: ProjectScheduleCommandId(commandId),
        idempotencyKey: ProjectScheduleIdempotencyKey(idempotencyKey),
        projectId: fixture.projectId,
        scheduleId: fixture.scheduleId,
        expectedScheduleRevision: ProjectScheduleRevision(scheduleRevision),
        taskId: fixture.taskId,
        expectedTaskRevision: ProjectScheduleTaskRevision(taskRevision),
        progressBasisPoints: progress,
      );

  group('ProjectScheduleCommandCanonicalizer', () {
    test('is deterministic and excludes attempt identity', () {
      final first = ProjectScheduleCommandCanonicalizer.canonicalize(
        progressCommand(),
      );
      final retry = ProjectScheduleCommandCanonicalizer.canonicalize(
        progressCommand(commandId: 'command-b', idempotencyKey: 'key-b'),
      );

      expect(first, retry);
      expect(first, contains('"formatVersion":1'));
      expect(first, contains('"type":"setTaskProgress"'));
      expect(first, isNot(contains('command-a')));
      expect(first, isNot(contains('key-a')));
    });

    test('changes when semantic command content or revisions change', () {
      final baseline = ProjectScheduleCommandCanonicalizer.canonicalize(
        progressCommand(),
      );

      expect(
        ProjectScheduleCommandCanonicalizer.canonicalize(
          progressCommand(progress: 4201),
        ),
        isNot(baseline),
      );
      expect(
        ProjectScheduleCommandCanonicalizer.canonicalize(
          progressCommand(scheduleRevision: 'schedule-r2'),
        ),
        isNot(baseline),
      );
      expect(
        ProjectScheduleCommandCanonicalizer.canonicalize(
          progressCommand(taskRevision: 'task-r2'),
        ),
        isNot(baseline),
      );
    });

    test('uses canonical ISO dates and preserves null date pairs', () {
      final command = SetProjectScheduleTaskDates(
        commandId: fixture.commandId,
        idempotencyKey: fixture.key,
        projectId: fixture.projectId,
        scheduleId: fixture.scheduleId,
        expectedScheduleRevision: fixture.scheduleRevision,
        taskId: fixture.taskId,
        expectedTaskRevision: fixture.taskRevision,
        plannedStart: ProjectCalendarDate(year: 2026, month: 2, day: 3),
        plannedFinish: ProjectCalendarDate(year: 2026, month: 2, day: 4),
      );
      final canonical = ProjectScheduleCommandCanonicalizer.canonicalize(
        command,
      );

      expect(canonical, contains('"plannedStart":"2026-02-03"'));
      expect(canonical, contains('"plannedFinish":"2026-02-04"'));

      final cleared = SetProjectScheduleTaskDates(
        commandId: fixture.commandId,
        idempotencyKey: fixture.key,
        projectId: fixture.projectId,
        scheduleId: fixture.scheduleId,
        expectedScheduleRevision: fixture.scheduleRevision,
        taskId: fixture.taskId,
        expectedTaskRevision: fixture.taskRevision,
        plannedStart: null,
        plannedFinish: null,
      );
      expect(
        ProjectScheduleCommandCanonicalizer.canonicalize(cleared),
        contains('"plannedStart":null'),
      );
    });

    test('encodes status and dependency command variants distinctly', () {
      final status = SetProjectScheduleTaskStatus(
        commandId: fixture.commandId,
        idempotencyKey: fixture.key,
        projectId: fixture.projectId,
        scheduleId: fixture.scheduleId,
        expectedScheduleRevision: fixture.scheduleRevision,
        taskId: fixture.taskId,
        expectedTaskRevision: fixture.taskRevision,
        status: ProjectScheduleTaskStatus.blocked,
      );
      final edge = ProjectScheduleDependency(
        predecessorTaskId: fixture.taskId,
        successorTaskId: ProjectScheduleTaskId('task-2'),
      );
      final add = AddProjectScheduleDependency(
        commandId: fixture.commandId,
        idempotencyKey: fixture.key,
        projectId: fixture.projectId,
        scheduleId: fixture.scheduleId,
        expectedScheduleRevision: fixture.scheduleRevision,
        dependency: edge,
      );
      final remove = RemoveProjectScheduleDependency(
        commandId: fixture.commandId,
        idempotencyKey: fixture.key,
        projectId: fixture.projectId,
        scheduleId: fixture.scheduleId,
        expectedScheduleRevision: fixture.scheduleRevision,
        dependency: edge,
      );

      final statusJson =
          ProjectScheduleCommandCanonicalizer.canonicalize(status);
      final addJson = ProjectScheduleCommandCanonicalizer.canonicalize(add);
      final removeJson =
          ProjectScheduleCommandCanonicalizer.canonicalize(remove);

      expect(statusJson, contains('"status":"blocked"'));
      expect(addJson, contains('"type":"addDependency"'));
      expect(removeJson, contains('"type":"removeDependency"'));
      expect(addJson, isNot(removeJson));
    });
  });
}

final class _Fixture {
  final commandId = ProjectScheduleCommandId('command-1');
  final key = ProjectScheduleIdempotencyKey('key-1');
  final projectId = ProjectId('project-1');
  final scheduleId = ProjectScheduleId('schedule-1');
  final scheduleRevision = ProjectScheduleRevision('schedule-r1');
  final taskId = ProjectScheduleTaskId('task-1');
  final taskRevision = ProjectScheduleTaskRevision('task-r1');
}
