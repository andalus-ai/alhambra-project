import 'project_schedule_command.dart';
import 'project_schedule_command_execution_context.dart';
import 'project_schedule_command_port.dart';
import 'project_schedule_command_result.dart';

/// Host-provided authorization check for one command in an authenticated scope.
///
/// Implementations must evaluate current authorization on every invocation,
/// including retries. Do not infer permission from command IDs, revisions or
/// idempotency keys.
abstract interface class ProjectScheduleCommandAuthorizer {
  Future<bool> isAuthorized({
    required ProjectScheduleCommandExecutionContext context,
    required ProjectScheduleCommand command,
  });
}

/// Decorates a command port so authorization always runs before delegation.
///
/// This gate prevents an inner adapter's idempotency replay from bypassing
/// authorization. The inner adapter must still enforce resource scoping and
/// transaction invariants; this decorator is not a substitute for those checks.
final class AuthorizedProjectScheduleCommandPort
    implements ProjectScheduleCommandPort {
  const AuthorizedProjectScheduleCommandPort({
    required ProjectScheduleCommandAuthorizer authorizer,
    required ProjectScheduleCommandPort delegate,
  }) : _authorizer = authorizer,
       _delegate = delegate;

  final ProjectScheduleCommandAuthorizer _authorizer;
  final ProjectScheduleCommandPort _delegate;

  @override
  Future<ProjectScheduleCommandResult> execute({
    required ProjectScheduleCommandExecutionContext context,
    required ProjectScheduleCommand command,
  }) async {
    final authorized = await _authorizer.isAuthorized(
      context: context,
      command: command,
    );
    if (!authorized) {
      return const ProjectScheduleCommandRejected(
        ProjectScheduleCommandFailureCode.accessDenied,
      );
    }
    return _delegate.execute(context: context, command: command);
  }
}
