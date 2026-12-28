import 'project_schedule_id.dart';

/// A directed finish-to-start dependency from predecessor to successor.
///
/// The initial domain model supports zero lag only. Calendar-aware lag and
/// alternative relation types require a separate working-calendar contract.
final class ProjectScheduleDependency {
  ProjectScheduleDependency({
    required this.predecessorTaskId,
    required this.successorTaskId,
  }) {
    if (predecessorTaskId == successorTaskId) {
      throw ArgumentError('A task cannot depend on itself');
    }
  }

  final ProjectScheduleTaskId predecessorTaskId;
  final ProjectScheduleTaskId successorTaskId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectScheduleDependency &&
          other.predecessorTaskId == predecessorTaskId &&
          other.successorTaskId == successorTaskId;

  @override
  int get hashCode => Object.hash(predecessorTaskId, successorTaskId);
}
