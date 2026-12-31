import 'package:ky_project_core/ky_project_core.dart';

import 'project_schedule_assignee_reference.dart';
import 'project_schedule_id.dart';
import 'project_schedule_task.dart';

/// Fields supported by the bounded task-list query contract.
enum ProjectScheduleTaskSortField { id, title, status, priority }

enum ProjectScheduleSortDirection { ascending, descending }

/// Immutable, bounded filters for one schedule's task collection.
///
/// Empty filter sets mean "all values". Implementations must apply the filters
/// before the result limit and use task ID as a stable final sort tie-breaker.
final class ProjectScheduleTaskQuery {
  ProjectScheduleTaskQuery({
    required this.projectId,
    required this.scheduleId,
    Iterable<ProjectScheduleTaskStatus> statuses = const [],
    Iterable<ProjectScheduleTaskPriority> priorities = const [],
    Iterable<ProjectScheduleTaskKind> kinds = const [],
    this.assigneeReference,
    String? titleContains,
    this.sortField = ProjectScheduleTaskSortField.id,
    this.sortDirection = ProjectScheduleSortDirection.ascending,
    this.limit = 50,
  })  : statuses = Set.unmodifiable(statuses),
        priorities = Set.unmodifiable(priorities),
        kinds = Set.unmodifiable(kinds),
        titleContains = _normalizeSearch(titleContains) {
    if (limit < 1 || limit > 100) {
      throw ArgumentError.value(limit, 'limit', 'must be between 1 and 100');
    }
  }

  final ProjectId projectId;
  final ProjectScheduleId scheduleId;
  final Set<ProjectScheduleTaskStatus> statuses;
  final Set<ProjectScheduleTaskPriority> priorities;
  final Set<ProjectScheduleTaskKind> kinds;
  final ProjectScheduleAssigneeReference? assigneeReference;
  final String? titleContains;
  final ProjectScheduleTaskSortField sortField;
  final ProjectScheduleSortDirection sortDirection;
  final int limit;

  static String? _normalizeSearch(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty
        ? null
        : normalized.toLowerCase();
  }
}
