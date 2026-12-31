import 'dart:convert';

import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';

/// Versioned JSON codec for persisted Project Schedule aggregate snapshots.
final class ProjectScheduleSqliteCodec {
  const ProjectScheduleSqliteCodec();
  static const int currentVersion = 1;

  String encode(ProjectSchedule schedule) => jsonEncode({
    'version': currentVersion,
    'id': schedule.id.value,
    'projectId': schedule.projectId.value,
    'revision': schedule.revision.value,
    'name': schedule.name,
    'calendarId': schedule.calendarId,
    'tasks': schedule.tasks.map(_encodeTask).toList(growable: false),
    'dependencies': schedule.dependencies.map((item) => {
      'predecessorTaskId': item.predecessorTaskId.value,
      'successorTaskId': item.successorTaskId.value,
    }).toList(growable: false),
  });

  ProjectSchedule decode(String payload) {
    final root = _object(jsonDecode(payload), 'schedule');
    final version = _integer(root, 'version');
    if (version != currentVersion) {
      throw FormatException('Unsupported Project Schedule payload version: $version');
    }
    final tasks = _array(root, 'tasks')
        .map((value) => _decodeTask(_object(value, 'task')))
        .toList(growable: false);
    final dependencies = _array(root, 'dependencies').map((value) {
      final item = _object(value, 'dependency');
      return ProjectScheduleDependency(
        predecessorTaskId: ProjectScheduleTaskId(_string(item, 'predecessorTaskId')),
        successorTaskId: ProjectScheduleTaskId(_string(item, 'successorTaskId')),
      );
    }).toList(growable: false);
    return ProjectSchedule(
      id: ProjectScheduleId(_string(root, 'id')),
      projectId: ProjectId(_string(root, 'projectId')),
      revision: ProjectScheduleRevision(_string(root, 'revision')),
      name: _nullableString(root, 'name'),
      calendarId: _nullableString(root, 'calendarId'),
      tasks: tasks,
      dependencies: dependencies,
    );
  }

  static Map<String, Object?> _encodeTask(ProjectScheduleTask task) => {
    'id': task.id.value,
    'title': task.title,
    'description': task.description,
    'revision': task.revision.value,
    'kind': task.kind.name,
    'plannedStart': task.plannedStart?.toString(),
    'plannedFinish': task.plannedFinish?.toString(),
    'status': task.status.name,
    'progressBasisPoints': task.progressBasisPoints,
    'priority': task.priority.name,
    'parentTaskId': task.parentTaskId?.value,
    'assigneeReferences': task.assigneeReferences.map((item) => {
      'referenceId': item.referenceId,
      'kind': item.kind.name,
    }).toList(growable: false),
  };

  static ProjectScheduleTask _decodeTask(Map<String, dynamic> value) {
    final assignees = _array(value, 'assigneeReferences').map((entry) {
      final item = _object(entry, 'assignee reference');
      return ProjectScheduleAssigneeReference(
        referenceId: _string(item, 'referenceId'),
        kind: ProjectScheduleAssigneeKind.values.byName(_string(item, 'kind')),
      );
    }).toList(growable: false);
    final start = _nullableString(value, 'plannedStart');
    final finish = _nullableString(value, 'plannedFinish');
    final parent = _nullableString(value, 'parentTaskId');
    return ProjectScheduleTask(
      id: ProjectScheduleTaskId(_string(value, 'id')),
      title: _string(value, 'title'),
      description: _nullableString(value, 'description'),
      revision: ProjectScheduleTaskRevision(_string(value, 'revision')),
      kind: ProjectScheduleTaskKind.values.byName(_string(value, 'kind')),
      plannedStart: start == null ? null : ProjectCalendarDate.parse(start),
      plannedFinish: finish == null ? null : ProjectCalendarDate.parse(finish),
      status: ProjectScheduleTaskStatus.values.byName(_string(value, 'status')),
      progressBasisPoints: _integer(value, 'progressBasisPoints'),
      priority: ProjectScheduleTaskPriority.values.byName(_string(value, 'priority')),
      parentTaskId: parent == null ? null : ProjectScheduleTaskId(parent),
      assigneeReferences: assignees,
    );
  }

  static Map<String, dynamic> _object(Object? value, String field) {
    if (value is! Map<String, dynamic>) throw FormatException('Invalid schedule $field payload');
    return value;
  }
  static List<dynamic> _array(Map<String, dynamic> value, String key) {
    final result = value[key];
    if (result is! List) throw FormatException('Invalid schedule field: $key');
    return result;
  }
  static String _string(Map<String, dynamic> value, String key) {
    final result = value[key];
    if (result is! String) throw FormatException('Invalid schedule field: $key');
    return result;
  }
  static String? _nullableString(Map<String, dynamic> value, String key) {
    final result = value[key];
    if (result == null) return null;
    if (result is! String) throw FormatException('Invalid schedule field: $key');
    return result;
  }
  static int _integer(Map<String, dynamic> value, String key) {
    final result = value[key];
    if (result is! int) throw FormatException('Invalid schedule field: $key');
    return result;
  }
}
