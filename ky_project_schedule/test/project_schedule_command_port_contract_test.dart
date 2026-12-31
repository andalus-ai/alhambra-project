import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';
import 'package:test/test.dart';

import 'support/reference_project_schedule_command_port.dart';

void main() {
  late ProjectSchedule initialSchedule;
  late ProjectScheduleCommandExecutionContext context;
  late ReferenceProjectScheduleCommandPort port;

  setUp(() {
    final task = ProjectScheduleTask(
      id: ProjectScheduleTaskId('task-1'),
      title: 'Prepare foundation',
      revision: ProjectScheduleTaskRevision('1'),
    );
    initialSchedule = ProjectSchedule(
      id: ProjectScheduleId('schedule-1'),
      projectId: ProjectId('project-1'),
      revision: ProjectScheduleRevision('1'),
      tasks: [task],
    );
    context = ProjectScheduleCommandExecutionContext(
      authenticatedScope: _Scope(),
    );
    port = ReferenceProjectScheduleCommandPort(initialSchedule);
  });

  test('exact retry replays original result after revisions advance', () async {
    final first = await port.execute(
      context: context,
      command: _command(key: 'retry-1', progress: 2500),
    );
    final retry = await port.execute(
      context: context,
      command: _command(
        key: 'retry-1',
        progress: 2500,
        commandId: 'attempt-2',
      ),
    );

    expect(first, isA<ProjectScheduleCommandApplied>());
    final original = first as ProjectScheduleCommandApplied;
    final replay = retry as ProjectScheduleCommandApplied;
    expect(original.scheduleRevision.value, '2');
    expect(replay.scheduleRevision, original.scheduleRevision);
    expect(replay.taskRevision, original.taskRevision);
    expect(replay.replayed, isTrue);
    expect(port.schedule.revision.value, '2');
    expect(port.schedule.tasks.single.progressBasisPoints, 2500);
  });

  test('same scoped key with different canonical content conflicts', () async {
    await port.execute(
      context: context,
      command: _command(key: 'retry-1', progress: 2500),
    );
    final result = await port.execute(
      context: context,
      command: _command(key: 'retry-1', progress: 7500),
    );

    expect(result, isA<ProjectScheduleCommandIdempotencyConflict>());
    expect(port.schedule.revision.value, '2');
    expect(port.schedule.tasks.single.progressBasisPoints, 2500);
  });

  test('stale new command returns revision conflict without mutation', () async {
    await port.execute(
      context: context,
      command: _command(key: 'retry-1', progress: 2500),
    );
    final result = await port.execute(
      context: context,
      command: _command(key: 'retry-2', progress: 5000),
    );

    expect(result, isA<ProjectScheduleCommandRevisionConflict>());
    expect(port.schedule.revision.value, '2');
    expect(port.schedule.tasks.single.progressBasisPoints, 2500);
  });

  test('failed commit publishes neither state nor idempotency record', () async {
    port.failNextCommit = true;
    final failed = await port.execute(
      context: context,
      command: _command(key: 'retry-1', progress: 2500),
    );

    expect(failed, isA<ProjectScheduleCommandFailed>());
    expect(port.schedule, same(initialSchedule));

    final retry = await port.execute(
      context: context,
      command: _command(key: 'retry-1', progress: 2500),
    );
    expect(retry, isA<ProjectScheduleCommandApplied>());
    expect((retry as ProjectScheduleCommandApplied).replayed, isFalse);
    expect(port.schedule.revision.value, '2');
  });

  test('idempotency keys are isolated by authenticated scope identity',
      () async {
    final otherContext = ProjectScheduleCommandExecutionContext(
      authenticatedScope: _Scope(),
    );
    await port.execute(
      context: context,
      command: _command(key: 'shared-key', progress: 2500),
    );
    final result = await port.execute(
      context: otherContext,
      command: _command(key: 'shared-key', progress: 7500),
    );

    expect(result, isA<ProjectScheduleCommandRevisionConflict>());
    expect(port.schedule.tasks.single.progressBasisPoints, 2500);
  });

  test('concurrent duplicate submissions produce one mutation and one replay',
      () async {
    final results = await Future.wait([
      port.execute(
        context: context,
        command: _command(key: 'parallel-key', progress: 6000),
      ),
      port.execute(
        context: context,
        command: _command(
          key: 'parallel-key',
          progress: 6000,
          commandId: 'parallel-attempt-2',
        ),
      ),
    ]);

    final applied = results.cast<ProjectScheduleCommandApplied>().toList();
    expect(applied.length, 2);
    expect(applied.where((result) => !result.replayed).length, 1);
    expect(applied.where((result) => result.replayed).length, 1);
    expect(port.schedule.revision.value, '2');
    expect(port.schedule.tasks.single.progressBasisPoints, 6000);
  });
}

final class _Scope implements ProjectScheduleAuthenticatedScope {
  @override
  Object get opaqueScopeHandle => this;
}

SetProjectScheduleTaskProgress _command({
  required String key,
  required int progress,
  String commandId = 'attempt-1',
}) {
  return SetProjectScheduleTaskProgress(
    commandId: ProjectScheduleCommandId(commandId),
    idempotencyKey: ProjectScheduleIdempotencyKey(key),
    projectId: ProjectId('project-1'),
    scheduleId: ProjectScheduleId('schedule-1'),
    expectedScheduleRevision: ProjectScheduleRevision('1'),
    taskId: ProjectScheduleTaskId('task-1'),
    expectedTaskRevision: ProjectScheduleTaskRevision('1'),
    progressBasisPoints: progress,
  );
}
