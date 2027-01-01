import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';
import 'package:test/test.dart';

void main() {
  ProjectScheduleCommandIdentityFixture fixture() =>
      ProjectScheduleCommandIdentityFixture();

  group('ProjectScheduleCommand identity', () {
    test('normalizes opaque command and idempotency identifiers', () {
      final commandId = ProjectScheduleCommandId(' command-1 ');
      final key = ProjectScheduleIdempotencyKey(' retry-1 ');

      expect(commandId.value, 'command-1');
      expect(key.value, 'retry-1');
      expect(commandId, ProjectScheduleCommandId('command-1'));
      expect(key, ProjectScheduleIdempotencyKey('retry-1'));
      expect(() => ProjectScheduleCommandId(' '), throwsArgumentError);
      expect(() => ProjectScheduleIdempotencyKey(' '), throwsArgumentError);
    });
  });

  group('typed schedule commands', () {
    test('validates progress bounds and carries optimistic revisions', () {
      final f = fixture();
      final command = SetProjectScheduleTaskProgress(
        commandId: f.commandId,
        idempotencyKey: f.key,
        projectId: f.projectId,
        scheduleId: f.scheduleId,
        expectedScheduleRevision: f.scheduleRevision,
        taskId: f.taskId,
        expectedTaskRevision: f.taskRevision,
        progressBasisPoints: 7500,
      );

      expect(command.progressBasisPoints, 7500);
      expect(command.expectedScheduleRevision, f.scheduleRevision);
      expect(
        () => SetProjectScheduleTaskProgress(
          commandId: f.commandId,
          idempotencyKey: f.key,
          projectId: f.projectId,
          scheduleId: f.scheduleId,
          expectedScheduleRevision: f.scheduleRevision,
          taskId: f.taskId,
          expectedTaskRevision: f.taskRevision,
          progressBasisPoints: 10001,
        ),
        throwsArgumentError,
      );
    });

    test('requires complete ordered date pairs', () {
      final f = fixture();
      final start = ProjectCalendarDate(year: 2026, month: 2, day: 3);
      final finish = ProjectCalendarDate(year: 2026, month: 2, day: 2);
      expect(
        () => SetProjectScheduleTaskDates(
          commandId: f.commandId,
          idempotencyKey: f.key,
          projectId: f.projectId,
          scheduleId: f.scheduleId,
          expectedScheduleRevision: f.scheduleRevision,
          taskId: f.taskId,
          expectedTaskRevision: f.taskRevision,
          plannedStart: start,
          plannedFinish: null,
        ),
        throwsArgumentError,
      );
      expect(
        () => SetProjectScheduleTaskDates(
          commandId: f.commandId,
          idempotencyKey: f.key,
          projectId: f.projectId,
          scheduleId: f.scheduleId,
          expectedScheduleRevision: f.scheduleRevision,
          taskId: f.taskId,
          expectedTaskRevision: f.taskRevision,
          plannedStart: start,
          plannedFinish: finish,
        ),
        throwsArgumentError,
      );
    });

    test('represents lifecycle and dependency commands', () {
      final f = fixture();
      final status = SetProjectScheduleTaskStatus(
        commandId: f.commandId,
        idempotencyKey: f.key,
        projectId: f.projectId,
        scheduleId: f.scheduleId,
        expectedScheduleRevision: f.scheduleRevision,
        taskId: f.taskId,
        expectedTaskRevision: f.taskRevision,
        status: ProjectScheduleTaskStatus.blocked,
      );
      final edge = ProjectScheduleDependency(
        predecessorTaskId: f.taskId,
        successorTaskId: ProjectScheduleTaskId('task-2'),
      );
      final add = AddProjectScheduleDependency(
        commandId: f.commandId,
        idempotencyKey: f.key,
        projectId: f.projectId,
        scheduleId: f.scheduleId,
        expectedScheduleRevision: f.scheduleRevision,
        dependency: edge,
      );
      final remove = RemoveProjectScheduleDependency(
        commandId: f.commandId,
        idempotencyKey: f.key,
        projectId: f.projectId,
        scheduleId: f.scheduleId,
        expectedScheduleRevision: f.scheduleRevision,
        dependency: edge,
      );

      expect(status.status, ProjectScheduleTaskStatus.blocked);
      expect(add.dependency, edge);
      expect(remove.dependency, edge);
    });
  });

  group('command results', () {
    final schedule = ProjectSchedule(
      id: ProjectScheduleId('schedule-1'),
      projectId: ProjectId('project-1'),
      revision: ProjectScheduleRevision('revision-2'),
    );

    test('applied result returns the committed snapshot', () {
      final result = ProjectScheduleCommandApplied(schedule);
      expect(result.schedule, same(schedule));
    });

    test('conflict result returns current opaque revision', () {
      final result = ProjectScheduleCommandConflict(
        scheduleId: schedule.id,
        currentRevision: schedule.revision,
      );

      expect(result.scheduleId, schedule.id);
      expect(result.currentRevision, schedule.revision);
    });

    test('not found and rejected outcomes are explicit', () {
      expect(
        const ProjectScheduleCommandNotFound(),
        isA<ProjectScheduleCommandNotFound>(),
      );
      expect(
        const ProjectScheduleCommandRejected('schedule.task.invalid'),
        isA<ProjectScheduleCommandRejected>(),
      );
    });
  });
}
    test('models applied, replayed, conflicts, missing and failure outcomes',
        () {
      final f = fixture();
      final applied = ProjectScheduleCommandApplied(
        scheduleRevision: ProjectScheduleRevision('schedule-r2'),
        taskRevision: ProjectScheduleTaskRevision('task-r2'),
      );
      final replayed = ProjectScheduleCommandApplied(
        scheduleRevision: ProjectScheduleRevision('schedule-r2'),
        replayed: true,
      );
      final conflict = ProjectScheduleCommandRevisionConflict(
        expectedScheduleRevision: f.scheduleRevision,
        actualScheduleRevision: ProjectScheduleRevision('schedule-r2'),
        expectedTaskRevision: f.taskRevision,
        actualTaskRevision: ProjectScheduleTaskRevision('task-r2'),
      );
      const notFound = ProjectScheduleCommandNotFound();
      const duplicateKey = ProjectScheduleCommandIdempotencyConflict();
      const rejected = ProjectScheduleCommandRejected(
        ProjectScheduleCommandFailureCode.invalidCommand,
      );
      const failed = ProjectScheduleCommandFailed(
        ProjectScheduleCommandFailureCode.unavailable,
      );

      expect(applied.replayed, isFalse);
      expect(replayed.replayed, isTrue);
      expect(conflict.actualTaskRevision?.value, 'task-r2');
      expect(notFound, isA<ProjectScheduleCommandResult>());
      expect(duplicateKey, isA<ProjectScheduleCommandResult>());
      expect(rejected.code, ProjectScheduleCommandFailureCode.invalidCommand);
      expect(failed.code, ProjectScheduleCommandFailureCode.unavailable);
    });
  });
}

final class ProjectScheduleCommandIdentityFixture {
  final commandId = ProjectScheduleCommandId('command-1');
  final key = ProjectScheduleIdempotencyKey('retry-1');
  final projectId = ProjectId('project-1');
  final scheduleId = ProjectScheduleId('schedule-1');
  final scheduleRevision = ProjectScheduleRevision('schedule-r1');
  final taskId = ProjectScheduleTaskId('task-1');
  final taskRevision = ProjectScheduleTaskRevision('task-r1');
}
