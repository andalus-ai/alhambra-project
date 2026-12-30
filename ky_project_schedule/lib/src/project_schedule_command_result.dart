import 'project_schedule.dart';
import 'project_schedule_id.dart';

/// Outcome returned by the authoritative host after executing a command.
sealed class ProjectScheduleCommandResult {
  const ProjectScheduleCommandResult();
}

/// The command was applied, or an identical idempotent replay was recognized.
final class ProjectScheduleCommandApplied
    extends ProjectScheduleCommandResult {
  const ProjectScheduleCommandApplied(this.schedule);

  final ProjectSchedule schedule;
}

/// The expected revision did not match the current authoritative revision.
final class ProjectScheduleCommandConflict
    extends ProjectScheduleCommandResult {
  const ProjectScheduleCommandConflict({
    required this.scheduleId,
    required this.currentRevision,
  });

  final ProjectScheduleId scheduleId;
  final ProjectScheduleRevision currentRevision;
}

/// The addressed Project or schedule does not exist in the trusted scope.
final class ProjectScheduleCommandNotFound
    extends ProjectScheduleCommandResult {
  const ProjectScheduleCommandNotFound();
}

/// The command was rejected by domain validation or host policy.
///
/// Codes must be stable, non-sensitive identifiers. Do not return raw
/// exception messages, SQL, credentials or authorization policy internals.
final class ProjectScheduleCommandRejected
    extends ProjectScheduleCommandResult {
  const ProjectScheduleCommandRejected(this.code);

  final String code;
}
