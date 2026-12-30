import 'project_schedule_command.dart';
import 'project_schedule_command_result.dart';

/// Host-implemented mutation boundary for Project Schedule.
///
/// Implementations must authorize using authenticated host context, not IDs or
/// idempotency keys supplied by the command. The command, revision check,
/// idempotency record, aggregate write and audit/outbox intent must commit
/// atomically in one host transaction. A retry with the same scoped key and
/// same canonical command returns the original outcome; reuse with different
/// command content returns [ProjectScheduleCommandIdempotencyConflict].
abstract interface class ProjectScheduleCommandPort {
  Future<ProjectScheduleCommandResult> execute(
    ProjectScheduleCommand command,
  );
}
