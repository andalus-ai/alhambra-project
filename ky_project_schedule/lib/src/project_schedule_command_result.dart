import 'project_schedule_id.dart';

/// Stable, non-sensitive command failure categories.
enum ProjectScheduleCommandFailureCode {
  unavailable,
  invalidCommand,
  accessDenied,
  inconsistentData,
}

/// Explicit outcome of a schedule mutation.
sealed class ProjectScheduleCommandResult {
  const ProjectScheduleCommandResult();
}

/// Mutation committed successfully. Replays return the original committed
/// revisions with [replayed] set to true.
final class ProjectScheduleCommandApplied
    extends ProjectScheduleCommandResult {
  const ProjectScheduleCommandApplied({
    required this.scheduleRevision,
    this.taskRevision,
    this.replayed = false,
  });

  final ProjectScheduleRevision scheduleRevision;
  final ProjectScheduleTaskRevision? taskRevision;
  final bool replayed;
}

/// The schedule or task does not exist in the caller's authorized scope.
final class ProjectScheduleCommandNotFound
    extends ProjectScheduleCommandResult {
  const ProjectScheduleCommandNotFound();
}

/// The expected revision did not match the authoritative current revision.
final class ProjectScheduleCommandRevisionConflict
    extends ProjectScheduleCommandResult {
  const ProjectScheduleCommandRevisionConflict({
    required this.expectedScheduleRevision,
    required this.actualScheduleRevision,
    this.expectedTaskRevision,
    this.actualTaskRevision,
  });

  final ProjectScheduleRevision expectedScheduleRevision;
  final ProjectScheduleRevision actualScheduleRevision;
  final ProjectScheduleTaskRevision? expectedTaskRevision;
  final ProjectScheduleTaskRevision? actualTaskRevision;
}

/// An idempotency key was previously used for a different canonical command.
final class ProjectScheduleCommandIdempotencyConflict
    extends ProjectScheduleCommandResult {
  const ProjectScheduleCommandIdempotencyConflict();
}

/// The command is semantically invalid against the authoritative aggregate.
final class ProjectScheduleCommandRejected
    extends ProjectScheduleCommandResult {
  const ProjectScheduleCommandRejected(this.code);

  final ProjectScheduleCommandFailureCode code;
}

/// The host could not complete the command; details remain outside the API.
final class ProjectScheduleCommandFailed
    extends ProjectScheduleCommandResult {
  const ProjectScheduleCommandFailed(this.code);

  final ProjectScheduleCommandFailureCode code;
}
