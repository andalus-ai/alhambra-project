import 'package:ky_project_core/ky_project_core.dart';

import 'project_schedule_dependency.dart';
import 'project_schedule_id.dart';
import 'project_schedule_task.dart';

/// Immutable schedule aggregate snapshot for exactly one Project.
///
/// This is a storage-neutral domain value. It does not authorize access,
/// allocate revisions, persist changes or execute commands.
final class ProjectSchedule {
  ProjectSchedule({
    required this.id,
    required this.projectId,
    required this.revision,
    Iterable<ProjectScheduleTask> tasks = const [],
    Iterable<ProjectScheduleDependency> dependencies = const [],
    String? name,
    String? calendarId,
  })  : name = _normalizeOptional(name),
        calendarId = _normalizeOptional(calendarId),
        tasks = List.unmodifiable(tasks),
        dependencies = List.unmodifiable(dependencies) {
    _validateTasks();
    _validateDependencies();
  }

  final ProjectScheduleId id;
  final ProjectId projectId;
  final ProjectScheduleRevision revision;
  final String? name;

  /// Opaque reference to a host-owned working calendar.
  final String? calendarId;

  final List<ProjectScheduleTask> tasks;
  final List<ProjectScheduleDependency> dependencies;

  Map<ProjectScheduleTaskId, ProjectScheduleTask> get tasksById =>
      Map.unmodifiable({for (final task in tasks) task.id: task});

  void _validateTasks() {
    final taskIds = <ProjectScheduleTaskId>{};
    final taskById = <ProjectScheduleTaskId, ProjectScheduleTask>{};
    for (final task in tasks) {
      if (!taskIds.add(task.id)) {
        throw ArgumentError('Schedule contains duplicate task ID: ${task.id}');
      }
      taskById[task.id] = task;
    }

    for (final task in tasks) {
      final parentId = task.parentTaskId;
      if (parentId != null && !taskById.containsKey(parentId)) {
        throw ArgumentError(
          'Task ${task.id} references missing parent task: $parentId',
        );
      }
    }

    for (final task in tasks) {
      final visited = <ProjectScheduleTaskId>{};
      ProjectScheduleTask? current = task;
      while (current?.parentTaskId != null) {
        if (!visited.add(current!.id)) {
          throw ArgumentError('Schedule task hierarchy contains a cycle');
        }
        current = taskById[current.parentTaskId];
      }
      if (current != null && !visited.add(current.id)) {
        throw ArgumentError('Schedule task hierarchy contains a cycle');
      }
    }
  }

  void _validateDependencies() {
    final taskIds = tasks.map((task) => task.id).toSet();
    final edges = <ProjectScheduleDependency>{};
    final successors = <ProjectScheduleTaskId, List<ProjectScheduleTaskId>>{
      for (final id in taskIds) id: <ProjectScheduleTaskId>[],
    };
    final inDegree = <ProjectScheduleTaskId, int>{
      for (final id in taskIds) id: 0,
    };

    for (final dependency in dependencies) {
      final predecessor = dependency.predecessorTaskId;
      final successor = dependency.successorTaskId;
      if (!taskIds.contains(predecessor) || !taskIds.contains(successor)) {
        throw ArgumentError(
          'Dependency endpoints must both belong to this schedule',
        );
      }
      if (!edges.add(dependency)) {
        throw ArgumentError('Schedule contains a duplicate dependency edge');
      }
      successors[predecessor]!.add(successor);
      inDegree[successor] = inDegree[successor]! + 1;
    }

    final ready = <ProjectScheduleTaskId>[
      for (final entry in inDegree.entries)
        if (entry.value == 0) entry.key,
    ];
    var visitedCount = 0;
    while (ready.isNotEmpty) {
      final current = ready.removeLast();
      visitedCount++;
      for (final successor in successors[current]!) {
        final remaining = inDegree[successor]! - 1;
        inDegree[successor] = remaining;
        if (remaining == 0) ready.add(successor);
      }
    }

    if (visitedCount != taskIds.length) {
      throw ArgumentError('Schedule dependency graph contains a cycle');
    }
  }

  static String? _normalizeOptional(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}
