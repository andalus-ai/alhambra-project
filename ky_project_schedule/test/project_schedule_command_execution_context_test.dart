import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';
import 'package:test/test.dart';

void main() {
  test('command port receives trusted host context separately', () async {
    final scope = _TestScope();
    final context = ProjectScheduleCommandExecutionContext(
      authenticatedScope: scope,
    );
    final command = SetProjectScheduleTaskProgress(
      commandId: ProjectScheduleCommandId('cmd-1'),
      idempotencyKey: ProjectScheduleIdempotencyKey('retry-1'),
      projectId: ProjectId('project-1'),
      scheduleId: ProjectScheduleId('schedule-1'),
      expectedScheduleRevision: ProjectScheduleRevision('schedule-r1'),
      taskId: ProjectScheduleTaskId('task-1'),
      expectedTaskRevision: ProjectScheduleTaskRevision('task-r1'),
      progressBasisPoints: 5000,
    );
    final port = _RecordingPort();

    final result = await port.execute(context: context, command: command);

    expect(port.receivedContext, same(context));
    expect(port.receivedScope, same(scope));
    expect(port.receivedCommand, same(command));
    expect(result, isA<ProjectScheduleCommandApplied>());
  });

  test('authenticated scope is not part of canonical command content', () {
    final command = SetProjectScheduleTaskStatus(
      commandId: ProjectScheduleCommandId('cmd-1'),
      idempotencyKey: ProjectScheduleIdempotencyKey('retry-1'),
      projectId: ProjectId('project-1'),
      scheduleId: ProjectScheduleId('schedule-1'),
      expectedScheduleRevision: ProjectScheduleRevision('schedule-r1'),
      taskId: ProjectScheduleTaskId('task-1'),
      expectedTaskRevision: ProjectScheduleTaskRevision('task-r1'),
      status: ProjectScheduleTaskStatus.blocked,
    );
    final first = ProjectScheduleCommandCanonicalizer.canonicalize(command);
    final contextA = ProjectScheduleCommandExecutionContext(
      authenticatedScope: _TestScope(),
    );
    final contextB = ProjectScheduleCommandExecutionContext(
      authenticatedScope: _OtherTestScope(),
    );

    expect(
      contextA.authenticatedScope,
      isNot(same(contextB.authenticatedScope)),
    );
    expect(ProjectScheduleCommandCanonicalizer.canonicalize(command), first);
  });
}

final class _TestScope implements ProjectScheduleAuthenticatedScope {
  @override
  Object get opaqueScopeHandle => this;
}

final class _OtherTestScope implements ProjectScheduleAuthenticatedScope {
  @override
  Object get opaqueScopeHandle => this;
}

final class _RecordingPort implements ProjectScheduleCommandPort {
  ProjectScheduleCommandExecutionContext? receivedContext;
  ProjectScheduleCommand? receivedCommand;
  ProjectScheduleAuthenticatedScope? receivedScope;

  @override
  Future<ProjectScheduleCommandResult> execute({
    required ProjectScheduleCommandExecutionContext context,
    required ProjectScheduleCommand command,
  }) async {
    receivedContext = context;
    receivedCommand = command;
    receivedScope = context.authenticatedScope;
    return ProjectScheduleCommandApplied(
      scheduleRevision: ProjectScheduleRevision('schedule-r2'),
      taskRevision: ProjectScheduleTaskRevision('task-r2'),
    );
  }
}
