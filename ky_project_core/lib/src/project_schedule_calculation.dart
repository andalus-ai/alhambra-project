import 'project_calendar_date.dart';
import 'project_schedule.dart';
import 'project_schedule_dependency.dart';
import 'project_schedule_task.dart';

/// Input durations for a deterministic, calendar-day critical-path analysis.
///
/// Durations are elapsed calendar days: a duration of 1 finishes one day after
/// its start. This engine does not apply working-week, holiday, or resource
/// calendars. Every task must have an explicit duration, including milestones
/// (duration 0).
final class ProjectScheduleCalculationInput {
  ProjectScheduleCalculationInput({
    required this.projectStartDate,
    required Map<ProjectScheduleTaskId, int> durationDays,
  }) : durationDays = Map.unmodifiable(durationDays) {
    for (final entry in this.durationDays.entries) {
      if (entry.value < 0) {
        throw ArgumentError.value(
          entry.value,
          'durationDays[${entry.key}]',
          'must not be negative',
        );
      }
    }
  }

  final ProjectCalendarDate projectStartDate;
  final Map<ProjectScheduleTaskId, int> durationDays;
}

/// Calculated CPM values for one task, relative to [projectStartDate].
final class ProjectScheduleTaskCalculation {
  const ProjectScheduleTaskCalculation({
    required this.taskId,
    required this.earliestStart,
    required this.earliestFinish,
    required this.latestStart,
    required this.latestFinish,
    required this.totalFloatDays,
    required this.freeFloatDays,
  });

  final ProjectScheduleTaskId taskId;
  final ProjectCalendarDate earliestStart;
  final ProjectCalendarDate earliestFinish;
  final ProjectCalendarDate latestStart;
  final ProjectCalendarDate latestFinish;
  final int totalFloatDays;
  final int freeFloatDays;

  bool get isCritical => totalFloatDays == 0;
}

/// Immutable result of a complete forward/backward-pass calculation.
final class ProjectScheduleCalculation {
  ProjectScheduleCalculation({
    required this.projectStartDate,
    required this.projectFinishDate,
    required Map<ProjectScheduleTaskId, ProjectScheduleTaskCalculation> tasks,
    required Iterable<ProjectScheduleTaskId> criticalPathTaskIds,
  })  : tasks = Map.unmodifiable(tasks),
        criticalPathTaskIds = List.unmodifiable(criticalPathTaskIds);

  final ProjectCalendarDate projectStartDate;
  final ProjectCalendarDate projectFinishDate;
  final Map<ProjectScheduleTaskId, ProjectScheduleTaskCalculation> tasks;
  final List<ProjectScheduleTaskId> criticalPathTaskIds;

  ProjectScheduleTaskCalculation? taskById(ProjectScheduleTaskId id) =>
      tasks[id];

  int get durationDays =>
      projectStartDate.daysUntil(projectFinishDate);
}

/// Calculates earliest/latest dates, float, and a deterministic critical path.
///
/// Dependency constraints support FS, SS, FF, and SF relationships with
/// signed elapsed-calendar-day lag. Existing task start dates are treated as
/// earliest-start floors; existing end dates are treated as finish deadlines.
/// Negative total float is retained when a deadline cannot be met.
final class ProjectScheduleCalculator {
  const ProjectScheduleCalculator();

  ProjectScheduleCalculation calculate(
    ProjectSchedule schedule,
    ProjectScheduleCalculationInput input,
  ) {
    final taskIds = schedule.tasks.map((task) => task.id).toSet();
    final missing = taskIds.difference(input.durationDays.keys.toSet());
    final unknown = input.durationDays.keys.toSet().difference(taskIds);
    if (missing.isNotEmpty || unknown.isNotEmpty) {
      throw ArgumentError(
        'Duration map must contain exactly the schedule task IDs. '
        'Missing: $missing; unknown: $unknown.',
      );
    }

    final durations = input.durationDays;
    final tasksById = <ProjectScheduleTaskId, ProjectScheduleTask>{
      for (final task in schedule.tasks) task.id: task,
    };
    final order = _topologicalOrder(taskIds, schedule.dependencies);
    final earliestStart = <ProjectScheduleTaskId, int>{};
    final earliestFinish = <ProjectScheduleTaskId, int>{};

    for (final id in order) {
      final task = tasksById[id]!;
      var start = _offset(input.projectStartDate, task.startDate);
      for (final edge in schedule.dependencies.where(
        (item) => item.successorId == id,
      )) {
        final predecessorStart = earliestStart[edge.predecessorId]!;
        final predecessorFinish = earliestFinish[edge.predecessorId]!;
        final successorDuration = durations[id]!;
        final candidate = switch (edge.type) {
          ProjectScheduleDependencyType.finishToStart =>
            predecessorFinish + edge.lagDays,
          ProjectScheduleDependencyType.startToStart =>
            predecessorStart + edge.lagDays,
          ProjectScheduleDependencyType.finishToFinish =>
            predecessorFinish + edge.lagDays - successorDuration,
          ProjectScheduleDependencyType.startToFinish =>
            predecessorStart + edge.lagDays - successorDuration,
        };
        if (candidate > start) start = candidate;
      }
      earliestStart[id] = start;
      earliestFinish[id] = start + durations[id]!;
    }

    var projectFinish = earliestFinish.values.fold<int>(
      0,
      (value, finish) => finish > value ? finish : value,
    );
    final latestStart = <ProjectScheduleTaskId, int>{};
    final latestFinish = <ProjectScheduleTaskId, int>{};

    for (final id in order.reversed) {
      final task = tasksById[id]!;
      final duration = durations[id]!;
      var finish = projectFinish;
      if (task.endDate != null) {
        final deadline = input.projectStartDate.daysUntil(task.endDate!);
        if (deadline < finish) finish = deadline;
      }
      final successors = schedule.dependencies.where(
        (item) => item.predecessorId == id,
      );
      for (final edge in successors) {
        final successorStart = latestStart[edge.successorId]!;
        final successorFinish = latestFinish[edge.successorId]!;
        final candidate = switch (edge.type) {
          ProjectScheduleDependencyType.finishToStart =>
            successorStart - edge.lagDays,
          ProjectScheduleDependencyType.startToStart =>
            successorStart - edge.lagDays + duration,
          ProjectScheduleDependencyType.finishToFinish =>
            successorFinish - edge.lagDays,
          ProjectScheduleDependencyType.startToFinish =>
            successorFinish - edge.lagDays + duration,
        };
        if (candidate < finish) finish = candidate;
      }
      latestFinish[id] = finish;
      latestStart[id] = finish - duration;
    }

    final calculations = <ProjectScheduleTaskId,
        ProjectScheduleTaskCalculation>{};
    for (final id in order) {
      final start = earliestStart[id]!;
      final finish = earliestFinish[id]!;
      final lateStart = latestStart[id]!;
      final lateFinish = latestFinish[id]!;
      var freeFloat = projectFinish - finish;
      final outgoing = schedule.dependencies.where(
        (edge) => edge.predecessorId == id,
      );
      for (final edge in outgoing) {
        final successorStart = earliestStart[edge.successorId]!;
        final successorFinish = earliestFinish[edge.successorId]!;
        final gap = switch (edge.type) {
          ProjectScheduleDependencyType.finishToStart =>
            successorStart - finish - edge.lagDays,
          ProjectScheduleDependencyType.startToStart =>
            successorStart - start - edge.lagDays,
          ProjectScheduleDependencyType.finishToFinish =>
            successorFinish - finish - edge.lagDays,
          ProjectScheduleDependencyType.startToFinish =>
            successorFinish - start - edge.lagDays,
        };
        if (gap < freeFloat) freeFloat = gap;
      }
      calculations[id] = ProjectScheduleTaskCalculation(
        taskId: id,
        earliestStart: _dateAt(input.projectStartDate, start),
        earliestFinish: _dateAt(input.projectStartDate, finish),
        latestStart: _dateAt(input.projectStartDate, lateStart),
        latestFinish: _dateAt(input.projectStartDate, lateFinish),
        totalFloatDays: lateStart - start,
        freeFloatDays: freeFloat,
      );
    }

    final criticalPath = _criticalPath(
      order,
      schedule.dependencies,
      calculations,
      durations,
    );
    return ProjectScheduleCalculation(
      projectStartDate: input.projectStartDate,
      projectFinishDate: _dateAt(input.projectStartDate, projectFinish),
      tasks: calculations,
      criticalPathTaskIds: criticalPath,
    );
  }

  List<ProjectScheduleTaskId> _topologicalOrder(
    Set<ProjectScheduleTaskId> ids,
    List<ProjectScheduleDependency> dependencies,
  ) {
    final inDegree = <ProjectScheduleTaskId, int>{
      for (final id in ids) id: 0,
    };
    final adjacency = <ProjectScheduleTaskId, List<ProjectScheduleTaskId>>{};
    for (final edge in dependencies) {
      adjacency.putIfAbsent(edge.predecessorId, () => []).add(edge.successorId);
      inDegree[edge.successorId] = inDegree[edge.successorId]! + 1;
    }
    final ready = <ProjectScheduleTaskId>[
      for (final entry in inDegree.entries)
        if (entry.value == 0) entry.key,
    ]..sort((a, b) => a.value.compareTo(b.value));
    final result = <ProjectScheduleTaskId>[];
    var cursor = 0;
    while (cursor < ready.length) {
      final id = ready[cursor++];
      result.add(id);
      for (final next in adjacency[id] ?? const <ProjectScheduleTaskId>[]) {
        final degree = inDegree[next]! - 1;
        inDegree[next] = degree;
        if (degree == 0) {
          ready.add(next);
          ready.sort((a, b) => a.value.compareTo(b.value));
        }
      }
    }
    if (result.length != ids.length) {
      throw StateError('Cannot calculate a schedule with dependency cycles.');
    }
    return result;
  }

  List<ProjectScheduleTaskId> _criticalPath(
    List<ProjectScheduleTaskId> order,
    List<ProjectScheduleDependency> dependencies,
    Map<ProjectScheduleTaskId, ProjectScheduleTaskCalculation> values,
    Map<ProjectScheduleTaskId, int> durations,
  ) {
    final critical = values.values
        .where((value) => value.isCritical)
        .map((value) => value.taskId)
        .toSet();
    if (critical.isEmpty) return const [];
    final result = <ProjectScheduleTaskId>[];
    final visited = <ProjectScheduleTaskId>{};
    var current = order.firstWhere(
      (id) => critical.contains(id) &&
          !dependencies.any((edge) => edge.successorId == id &&
              critical.contains(edge.predecessorId)),
      orElse: () => order.firstWhere(critical.contains),
    );
    while (visited.add(current)) {
      result.add(current);
      final candidates = dependencies
          .where((edge) => edge.predecessorId == current &&
              critical.contains(edge.successorId))
          .where((edge) {
        final from = values[current]!;
        final to = values[edge.successorId]!;
        final requiredStart = switch (edge.type) {
          ProjectScheduleDependencyType.finishToStart =>
            from.earliestFinish,
          ProjectScheduleDependencyType.startToStart =>
            from.earliestStart,
          ProjectScheduleDependencyType.finishToFinish =>
            from.earliestFinish,
          ProjectScheduleDependencyType.startToFinish =>
            from.earliestStart,
        };
        final actualStart = switch (edge.type) {
          ProjectScheduleDependencyType.finishToStart =>
            requiredStart.daysUntil(to.earliestStart) == edge.lagDays,
          ProjectScheduleDependencyType.startToStart =>
            requiredStart.daysUntil(to.earliestStart) == edge.lagDays,
          ProjectScheduleDependencyType.finishToFinish =>
            requiredStart.daysUntil(to.earliestFinish) == edge.lagDays,
          ProjectScheduleDependencyType.startToFinish =>
            requiredStart.daysUntil(to.earliestFinish) == edge.lagDays,
        };
        return actualStart;
      }).toList()
        ..sort((a, b) => a.successorId.value.compareTo(b.successorId.value));
      if (candidates.isEmpty) break;
      current = candidates.first.successorId;
    }
    return result;
  }

  int _offset(ProjectCalendarDate baseline, ProjectCalendarDate? date) =>
      date == null ? 0 : baseline.daysUntil(date);

  ProjectCalendarDate _dateAt(ProjectCalendarDate baseline, int offset) {
    final value = baseline.toUtcDateTime().add(Duration(days: offset));
    if (value.year < 1 || value.year > 9999) {
      throw RangeError('Calculated date is outside supported years 0001–9999.');
    }
    return ProjectCalendarDate(
      year: value.year,
      month: value.month,
      day: value.day,
    );
  }
}
