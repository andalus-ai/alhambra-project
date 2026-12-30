import 'project_schedule_task.dart';

/// Scheduling relationship from a predecessor task to a successor task.
enum ProjectScheduleDependencyType {
  finishToStart,
  startToStart,
  finishToFinish,
  startToFinish,
}

/// Immutable directed dependency edge.
///
/// Positive lag delays the successor; negative lag represents a lead. The
/// domain stores the value but does not calculate working-day calendars.
final class ProjectScheduleDependency {
  const ProjectScheduleDependency({
    required this.predecessorId,
    required this.successorId,
    this.type = ProjectScheduleDependencyType.finishToStart,
    this.lagDays = 0,
  });

  final ProjectScheduleTaskId predecessorId;
  final ProjectScheduleTaskId successorId;
  final ProjectScheduleDependencyType type;
  final int lagDays;

  @override
  bool operator ==(Object other) =>
      other is ProjectScheduleDependency &&
      predecessorId == other.predecessorId &&
      successorId == other.successorId &&
      type == other.type &&
      lagDays == other.lagDays;

  @override
  int get hashCode =>
      Object.hash(predecessorId, successorId, type, lagDays);
}
