import 'package:ky_project_core/ky_project_core.dart';

import 'project_schedule_assignee_reference.dart';
import 'project_schedule_id.dart';

/// Whether a schedule item represents work or a zero-duration milestone.
enum ProjectScheduleTaskKind {
  task,
  milestone,
}

/// Schedule lifecycle status, independent of any board column.
enum ProjectScheduleTaskStatus {
  notStarted,
  inProgress,
  blocked,
  completed,
  cancelled,
}

/// Planning priority, independent of board ordering.
enum ProjectScheduleTaskPriority {
  low,
  normal,
  high,
  critical,
}

/// Immutable task state inside one Project Schedule.
final class ProjectScheduleTask {
  ProjectScheduleTask({
    required this.id,
    required String title,
    required this.revision,
    this.description,
    this.kind = ProjectScheduleTaskKind.task,
    this.plannedStart,
    this.plannedFinish,
    this.status = ProjectScheduleTaskStatus.notStarted,
    this.progressBasisPoints = 0,
    this.priority = ProjectScheduleTaskPriority.normal,
    this.parentTaskId,
    Iterable<ProjectScheduleAssigneeReference> assigneeReferences = const [],
  })  : title = _normalizeTitle(title),
        assigneeReferences = List.unmodifiable(assigneeReferences) {
    if ((plannedStart == null) != (plannedFinish == null)) {
      throw ArgumentError(
        'plannedStart and plannedFinish must both be set or both be absent',
      );
    }
    final start = plannedStart;
    final finish = plannedFinish;
    if (start != null && finish != null && finish < start) {
      throw ArgumentError.value(
        finish,
        'plannedFinish',
        'must be on or after plannedStart',
      );
    }
    if (kind == ProjectScheduleTaskKind.milestone &&
        (start == null || finish != start)) {
      throw ArgumentError(
        'A milestone requires equal plannedStart and plannedFinish dates',
      );
    }
    if (progressBasisPoints < 0 || progressBasisPoints > 10000) {
      throw ArgumentError.value(
        progressBasisPoints,
        'progressBasisPoints',
        'must be between 0 and 10000',
      );
    }
    if (this.assigneeReferences.toSet().length !=
        this.assigneeReferences.length) {
      throw ArgumentError('assigneeReferences must not contain duplicates');
    }
  }

  final ProjectScheduleTaskId id;
  final String title;
  final String? description;
  final ProjectScheduleTaskRevision revision;
  final ProjectScheduleTaskKind kind;
  final ProjectCalendarDate? plannedStart;
  final ProjectCalendarDate? plannedFinish;
  final ProjectScheduleTaskStatus status;
  final int progressBasisPoints;
  final ProjectScheduleTaskPriority priority;
  final ProjectScheduleTaskId? parentTaskId;
  final List<ProjectScheduleAssigneeReference> assigneeReferences;

  static String _normalizeTitle(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, 'title', 'must not be empty');
    }
    return normalized;
  }
}
