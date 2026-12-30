import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';
import 'package:test/test.dart';

void main() {
  group('ProjectScheduleIdempotencyKey', () {
    test('normalizes whitespace and compares by value', () {
      expect(
        ProjectScheduleIdempotencyKey('  request-1 ').value,
        'request-1',
      );
      expect(
        ProjectScheduleIdempotencyKey('request-1'),
        ProjectScheduleIdempotencyKey(' request-1 '),
      );
    });

    test('rejects an empty key', () {
      expect(
        () => ProjectScheduleIdempotencyKey('  '),
        throwsArgumentError,
      );
    });
  });

  group('schedule commands', () {
    final schedule = ProjectSchedule(
      id: ProjectScheduleId('schedule-1'),
      projectId: ProjectId('project-1'),
      revision: ProjectScheduleRevision('revision-1'),
    );

    test('create command carries immutable schedule and idempotency key', () {
      final command = CreateProjectSchedule(
        idempotencyKey: 'create-1',
        schedule: schedule,
      );

      expect(command.idempotencyKey.value, 'create-1');
      expect(command.schedule, same(schedule));
    });

    test('task mutation carries expected revision', () {
      final task = ProjectScheduleTask(
        id: ProjectScheduleTaskId('task-1'),
        title: 'Prepare site',
        revision: ProjectScheduleTaskRevision('task-revision-1'),
      );
      final command = PutProjectScheduleTask(
        idempotencyKey: 'put-task-1',
        scheduleId: schedule.id,
        expectedRevision: schedule.revision,
        task: task,
      );

      expect(command.expectedRevision, schedule.revision);
      expect(command.task, same(task));
    });

    test('dependency commands preserve typed edge identity', () {
      final edge = ProjectScheduleDependency(
        predecessorTaskId: ProjectScheduleTaskId('task-a'),
        successorTaskId: ProjectScheduleTaskId('task-b'),
      );
      final command = AddProjectScheduleDependency(
        idempotencyKey: 'add-edge-1',
        scheduleId: schedule.id,
        expectedRevision: schedule.revision,
        dependency: edge,
      );

      expect(command.dependency, same(edge));
      expect(command.scheduleId, schedule.id);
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
