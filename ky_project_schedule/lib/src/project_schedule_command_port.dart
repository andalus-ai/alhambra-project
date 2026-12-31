import 'project_schedule_command.dart';
import 'project_schedule_command_execution_context.dart';
import 'project_schedule_command_result.dart';

/// Host-implemented atomic mutation boundary for Project Schedule.
///
/// Authorization must derive exclusively from [context], never from command
/// IDs, project/schedule IDs, revisions or idempotency keys. The host owns
/// resource resolution and the transaction implementation.
///
/// One atomic commit must cover idempotency lookup/reservation, schedule/task
/// revision checks, aggregate mutation, and audit/outbox intent. A rollback
/// must not consume a key or expose partial state.
///
/// Concurrent requests with the same authenticated scope and idempotency key
/// must serialize (or use uniqueness plus retry). Equal canonical content
/// returns the original committed result with replayed=true; different
/// content returns an idempotency conflict. Check committed idempotency before
/// revisions so an exact retry remains a replay after revisions advance.
///
/// This is a contract, not a transaction implementation. Database isolation,
/// locking, durable storage and event delivery remain host responsibilities.
abstract interface class ProjectScheduleCommandPort {
  Future<ProjectScheduleCommandResult> execute({
    required ProjectScheduleCommandExecutionContext context,
    required ProjectScheduleCommand command,
  });
}
