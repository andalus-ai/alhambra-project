import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';
import 'package:test/test.dart';

void main() {
  test('authorization is evaluated before every delegated execution', () async {
    final authorizer = _SequenceAuthorizer([true, false]);
    final delegate = _RecordingPort();
    final port = AuthorizedProjectScheduleCommandPort(
      authorizer: authorizer,
      delegate: delegate,
    );
    final context = ProjectScheduleCommandExecutionContext(
      authenticatedScope: _Scope(),
    );
    final command = _command();

    final first = await port.execute(context: context, command: command);
    final deniedRetry = await port.execute(
      context: context,
      command: command,
    );

    expect(first, isA<ProjectScheduleCommandApplied>());
    expect(deniedRetry, isA<ProjectScheduleCommandRejected>());
    expect(
      (deniedRetry as ProjectScheduleCommandRejected).code,
      ProjectScheduleCommandFailureCode.accessDenied,
    );
    expect(authorizer.calls, 2);
    expect(delegate.calls, 1);
  });

  test('authorization exception prevents delegation (fail closed)', () async {
    final delegate = _RecordingPort();
    final port = AuthorizedProjectScheduleCommandPort(
      authorizer: _ThrowingAuthorizer(),
      delegate: delegate,
    );

    await expectLater(
      port.execute(
        context: ProjectScheduleCommandExecutionContext(
          authenticatedScope: _Scope(),
        ),
        command: _command(),
      ),
      throwsStateError,
    );
    expect(delegate.calls, 0);
  });
}

SetProjectScheduleTaskProgress _command() {
  return SetProjectScheduleTaskProgress(
    commandId: ProjectScheduleCommandId('cmd-1'),
    idempotencyKey: ProjectScheduleIdempotencyKey('retry-1'),
    projectId: ProjectId('project-1'),
    scheduleId: ProjectScheduleId('schedule-1'),
    expectedScheduleRevision: ProjectScheduleRevision('r1'),
    taskId: ProjectScheduleTaskId('task-1'),
    expectedTaskRevision: ProjectScheduleTaskRevision('t1'),
    progressBasisPoints: 5000,
  );
}

final class _Scope implements ProjectScheduleAuthenticatedScope {
  @override
  Object get opaqueScopeHandle => this;
}

final class _SequenceAuthorizer implements ProjectScheduleCommandAuthorizer {
  _SequenceAuthorizer(this._answers);

  final List<bool> _answers;
  int calls = 0;

  @override
  Future<bool> isAuthorized({
    required ProjectScheduleCommandExecutionContext context,
    required ProjectScheduleCommand command,
  }) async {
    return _answers[calls++];
  }
}

final class _ThrowingAuthorizer implements ProjectScheduleCommandAuthorizer {
  @override
  Future<bool> isAuthorized({
    required ProjectScheduleCommandExecutionContext context,
    required ProjectScheduleCommand command,
  }) {
    throw StateError('authorization service unavailable');
  }
}

final class _RecordingPort implements ProjectScheduleCommandPort {
  int calls = 0;

  @override
  Future<ProjectScheduleCommandResult> execute({
    required ProjectScheduleCommandExecutionContext context,
    required ProjectScheduleCommand command,
  }) async {
    calls++;
    return ProjectScheduleCommandApplied(
      scheduleRevision: ProjectScheduleRevision('r2'),
      taskRevision: ProjectScheduleTaskRevision('t2'),
    );
  }
}
