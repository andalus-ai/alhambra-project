import 'package:ky_project_core/ky_project_core.dart';

import 'project_schedule_command_identity.dart';
import 'project_schedule_dependency.dart';
import 'project_schedule_id.dart';
import 'project_schedule_task.dart';

/// Stable, caller-generated key used by a host adapter for command deduplication.
///
/// This value is not a security credential. The authoritative host must scope
/// it to the authenticated tenant/workspace and retain outcomes transactionally.
final class ProjectScheduleIdempotencyKey {
  ProjectScheduleIdempotencyKey(String value) : value = _normalize(value);

  final String value;

  static String _normalize(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, 'value', 'must not be empty');
    }
    return normalized;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectScheduleIdempotencyKey && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// Base type for a schedule mutation request.
///
/// Commands deliberately carry no principal, tenant or workspace identity.
/// Those values must come from the trusted host session, never from UI input.
sealed class ProjectScheduleCommand {
  ProjectScheduleCommand({required String idempotencyKey})
      : idempotencyKey = ProjectScheduleIdempotencyKey(idempotencyKey);

  final ProjectScheduleIdempotencyKey idempotencyKey;
}

/// Creates a schedule with a host-assigned initial revision.
final class CreateProjectSchedule extends ProjectScheduleCommand {
  CreateProjectSchedule({
    required super.idempotencyKey,
    required this.schedule,
  });

  final ProjectSchedule schedule;
}

/// Replaces one task using the schedule's expected revision.
final class PutProjectScheduleTask extends ProjectScheduleCommand {
  PutProjectScheduleTask({
    required super.idempotencyKey,
    required this.scheduleId,
    required this.expectedRevision,
    required this.task,
  });

  final ProjectScheduleId scheduleId;
  final ProjectScheduleRevision expectedRevision;
  final ProjectScheduleTask task;
}

/// Removes a task using the schedule's expected revision.
///
/// The domain must reject removal while hierarchy/dependency references remain.
final class RemoveProjectScheduleTask extends ProjectScheduleCommand {
  RemoveProjectScheduleTask({
    required super.idempotencyKey,
    required this.scheduleId,
    required this.expectedRevision,
    required this.taskId,
  });

  final ProjectScheduleId scheduleId;
  final ProjectScheduleRevision expectedRevision;
  final ProjectScheduleTaskId taskId;
}

/// Adds a dependency using the schedule's expected revision.
final class AddProjectScheduleDependency extends ProjectScheduleCommand {
  AddProjectScheduleDependency({
    required super.idempotencyKey,
    required this.scheduleId,
    required this.expectedRevision,
    required this.dependency,
  });

  final ProjectScheduleId scheduleId;
  final ProjectScheduleRevision expectedRevision;
  final ProjectScheduleDependency dependency;
}

/// Removes a dependency using the schedule's expected revision.
final class RemoveProjectScheduleDependency extends ProjectScheduleCommand {
  RemoveProjectScheduleDependency({
    required super.idempotencyKey,
    required this.scheduleId,
    required this.expectedRevision,
    required this.dependency,
  });

  final ProjectScheduleId scheduleId;
  final ProjectScheduleRevision expectedRevision;
  final ProjectScheduleDependency dependency;
}
