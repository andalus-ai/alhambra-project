import 'project_id.dart';
import 'project_schedule_dependency.dart';
import 'project_schedule_task.dart';

/// Immutable project schedule aggregate with validated task relationships.
///
/// A new aggregate value is returned for every change. Persistence, command
/// authorization, audit, and transaction boundaries belong to the host.
final class ProjectSchedule {
  ProjectSchedule({
    required this.projectId,
    required String title,
    required Iterable<ProjectScheduleTask> tasks,
    Iterable<ProjectScheduleDependency> dependencies = const [],
    this.revision = 0,
  })  : title = _validateTitle(title),
        tasks = List.unmodifiable(tasks),
        dependencies = List.unmodifiable(dependencies) {
    if (revision < 0) {
      throw ArgumentError.value(revision, 'revision', 'must not be negative');
    }
    _validate();
  }

  final ProjectId projectId;
  final String title;
  final List<ProjectScheduleTask> tasks;
  final List<ProjectScheduleDependency> dependencies;
  final int revision;

  ProjectScheduleTask? taskById(ProjectScheduleTaskId id) {
    for (final task in tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  ProjectSchedule addTask(ProjectScheduleTask task) {
    if (taskById(task.id) != null) {
      throw ArgumentError.value(task.id, 'task.id', 'already exists');
    }
    return _next(tasks: [...tasks, task]);
  }

  ProjectSchedule replaceTask(ProjectScheduleTask task) {
    final index = tasks.indexWhere((item) => item.id == task.id);
    if (index < 0) {
      throw ArgumentError.value(task.id, 'task.id', 'does not exist');
    }
    final nextTasks = [...tasks];
    nextTasks[index] = task;
    return _next(tasks: nextTasks);
  }

  ProjectSchedule removeTask(ProjectScheduleTaskId id) {
    if (taskById(id) == null) {
      throw ArgumentError.value(id, 'id', 'does not exist');
    }
    if (tasks.any((task) => task.parentId == id) ||
        dependencies.any(
          (edge) => edge.predecessorId == id || edge.successorId == id,
        )) {
      throw ArgumentError.value(
        id,
        'id',
        'cannot remove a task while relationships reference it',
      );
    }
    return _next(tasks: tasks.where((task) => task.id != id));
  }

  ProjectSchedule addDependency(ProjectScheduleDependency dependency) {
    if (dependencies.contains(dependency)) {
      throw ArgumentError.value(
        dependency,
        'dependency',
        'already exists',
      );
    }
    return _next(dependencies: [...dependencies, dependency]);
  }

  ProjectSchedule removeDependency(ProjectScheduleDependency dependency) {
    if (!dependencies.contains(dependency)) {
      throw ArgumentError.value(
        dependency,
        'dependency',
        'does not exist',
      );
    }
    return _next(
      dependencies: dependencies.where((edge) => edge != dependency),
    );
  }

  ProjectSchedule _next({
    Iterable<ProjectScheduleTask>? tasks,
    Iterable<ProjectScheduleDependency>? dependencies,
  }) =>
      ProjectSchedule(
        projectId: projectId,
        title: title,
        tasks: tasks ?? this.tasks,
        dependencies: dependencies ?? this.dependencies,
        revision: revision + 1,
      );

  void _validate() {
    final byId = <ProjectScheduleTaskId, ProjectScheduleTask>{};
    for (final task in tasks) {
      if (byId.containsKey(task.id)) {
        throw ArgumentError.value(task.id, 'tasks', 'contains duplicate IDs');
      }
      byId[task.id] = task;
    }

    for (final task in tasks) {
      final parentId = task.parentId;
      if (parentId != null && !byId.containsKey(parentId)) {
        throw ArgumentError.value(
          parentId,
          'parentId',
          'must reference a task in this schedule',
        );
      }
      if (parentId == task.id) {
        throw ArgumentError.value(parentId, 'parentId', 'cannot reference itself');
      }
    }
    _validateParentAcyclic(byId);

    final seenEdges = <ProjectScheduleDependency>{};
    final adjacency = <ProjectScheduleTaskId, List<ProjectScheduleTaskId>>{};
    for (final edge in dependencies) {
      if (!byId.containsKey(edge.predecessorId) ||
          !byId.containsKey(edge.successorId)) {
        throw ArgumentError.value(
          edge,
          'dependencies',
          'both endpoints must exist in this schedule',
        );
      }
      if (edge.predecessorId == edge.successorId) {
        throw ArgumentError.value(edge, 'dependency', 'cannot reference itself');
      }
      if (!seenEdges.add(edge)) {
        throw ArgumentError.value(edge, 'dependencies', 'contains duplicates');
      }
      adjacency.putIfAbsent(edge.predecessorId, () => []).add(edge.successorId);
    }
    _validateDependencyAcyclic(byId.keys, adjacency);
  }

  void _validateParentAcyclic(
    Map<ProjectScheduleTaskId, ProjectScheduleTask> byId,
  ) {
    final complete = <ProjectScheduleTaskId>{};
    for (final task in tasks) {
      var current = task;
      final path = <ProjectScheduleTaskId>{};
      while (true) {
        if (!path.add(current.id)) {
          throw ArgumentError.value(task.id, 'tasks', 'parent hierarchy contains a cycle');
        }
        if (complete.contains(current.id)) break;
        final parentId = current.parentId;
        if (parentId == null) break;
        current = byId[parentId]!;
      }
      complete.addAll(path);
    }
  }

  void _validateDependencyAcyclic(
    Iterable<ProjectScheduleTaskId> ids,
    Map<ProjectScheduleTaskId, List<ProjectScheduleTaskId>> adjacency,
  ) {
    final inDegree = <ProjectScheduleTaskId, int>{
      for (final id in ids) id: 0,
    };
    for (final successors in adjacency.values) {
      for (final successor in successors) {
        inDegree[successor] = inDegree[successor]! + 1;
      }
    }

    final ready = <ProjectScheduleTaskId>[
      for (final entry in inDegree.entries)
        if (entry.value == 0) entry.key,
    ];
    var visitedCount = 0;
    var cursor = 0;
    while (cursor < ready.length) {
      final id = ready[cursor++];
      visitedCount++;
      for (final successor in adjacency[id] ?? const <ProjectScheduleTaskId>[]) {
        final remaining = inDegree[successor]! - 1;
        inDegree[successor] = remaining;
        if (remaining == 0) ready.add(successor);
      }
    }

    if (visitedCount != inDegree.length) {
      throw ArgumentError.value(
        dependencies,
        'dependencies',
        'dependency graph contains a cycle',
      );
    }
  }

  static String _validateTitle(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, 'title', 'must not be empty');
    }
    return normalized;
  }
}
