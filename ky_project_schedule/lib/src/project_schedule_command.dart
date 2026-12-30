import 'package:ky_project_core/ky_project_core.dart';

import 'project_schedule_dependency.dart';
import 'project_schedule_id.dart';

/// Common metadata for a schedule mutation.
///
/// Expected revisions are opaque concurrency tokens issued by the host. They
/// are never interpreted as authorization or tenant scope.
sealed class ProjectScheduleCommand {
  const ProjectScheduleCommand({
    required this.commandId,
    required this.idempotencyKey,
    required this.projectId,
    required this.scheduleId,
    required this.expectedScheduleRevision,
  });

  final ProjectScheduleCommandId commandId;
  final ProjectScheduleIdempotencyKey idempotencyKey;
  final ProjectId projectId;
  final ProjectScheduleId scheduleId;
  final ProjectScheduleRevision expectedScheduleRevision;
}

/// Changes task progress using integer basis points (0–10,000).
final class SetProjectScheduleTaskProgress
    extends ProjectScheduleCommand {
  SetProjectScheduleTaskProgress({
    required super.commandId,
    required super.idempotencyKey,
    required super.projectId,
    required super.scheduleId,
    required super.expectedScheduleRevision,
    required this.taskId,
    required this.expectedTaskRevision,
    required this.progressBasisPoints,
  }) {
    if (progressBasisPoints < 0 || progressBasisPoints > 10000) {
      throw ArgumentError.value(
        progressBasisPoints,
        'progressBasisPoints',
        'must be between 0 and 10000',
      );
    }
  }

  final ProjectScheduleTaskId taskId;
  final ProjectScheduleTaskRevision expectedTaskRevision;
  final int progressBasisPoints;
}

/// Changes a task's lifecycle status independently of board-column state.
final class SetProjectScheduleTaskStatus extends ProjectScheduleCommand {
  const SetProjectScheduleTaskStatus({
    required super.commandId,
    required super.idempotencyKey,
    required super.projectId,
    required super.scheduleId,
    required super.expectedScheduleRevision,
    required this.taskId,
    required this.expectedTaskRevision,
    required this.status,
  });

  final ProjectScheduleTaskId taskId;
  final ProjectScheduleTaskRevision expectedTaskRevision;
  final ProjectScheduleTaskStatus status;
}

/// Replaces a task's planned date pair; both dates must be present or absent.
final class SetProjectScheduleTaskDates extends ProjectScheduleCommand {
  SetProjectScheduleTaskDates({
    required super.commandId,
    required super.idempotencyKey,
    required super.projectId,
    required super.scheduleId,
    required super.expectedScheduleRevision,
    required this.taskId,
    required this.expectedTaskRevision,
    required this.plannedStart,
    required this.plannedFinish,
  }) {
    if ((plannedStart == null) != (plannedFinish == null)) {
      throw ArgumentError(
        'plannedStart and plannedFinish must both be set or both be absent',
      );
    }
    if (plannedStart != null && plannedFinish! < plannedStart!) {
      throw ArgumentError('plannedFinish must not precede plannedStart');
    }
    if (plannedStart != null && plannedFinish != null &&
        plannedStart != plannedFinish &&
        isMilestone) {
      throw ArgumentError('A milestone must have one planned date');
    }
  }

  final ProjectScheduleTaskId taskId;
  final ProjectScheduleTaskRevision expectedTaskRevision;
  final ProjectCalendarDate? plannedStart;
  final ProjectCalendarDate? plannedFinish;

  /// The host checks the stored task kind before applying this command.
  ///
  /// A date command cannot safely declare task kind without loading the
  /// authoritative aggregate, so milestone validation remains host-enforced.
  bool get isMilestone => false;
}

/// Adds a finish-to-start dependency edge after aggregate graph validation.
final class AddProjectScheduleDependency extends ProjectScheduleCommand {
  const AddProjectScheduleDependency({
    required super.commandId,
    required super.idempotencyKey,
    required super.projectId,
    required super.scheduleId,
    required super.expectedScheduleRevision,
    required this.dependency,
  });

  final ProjectScheduleDependency dependency;
}

/// Removes one exact directed dependency edge.
final class RemoveProjectScheduleDependency extends ProjectScheduleCommand {
  const RemoveProjectScheduleDependency({
    required super.commandId,
    required super.idempotencyKey,
    required super.projectId,
    required super.scheduleId,
    required super.expectedScheduleRevision,
    required this.dependency,
  });

  final ProjectScheduleDependency dependency;
}
