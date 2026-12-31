import 'package:ky_project_core/ky_project_core.dart';

import 'project_schedule.dart';
import 'project_schedule_assignee_reference.dart';
import 'project_schedule_id.dart';
import 'project_schedule_task.dart';

/// Stable, storage-neutral projection of a schedule for read consumers.
final class ProjectScheduleSummary {
  ProjectScheduleSummary.fromSchedule(ProjectSchedule schedule)
      : id = schedule.id,
        projectId = schedule.projectId,
        revision = schedule.revision,
        name = schedule.name,
        calendarId = schedule.calendarId,
        taskCount = schedule.tasks.length,
        completedTaskCount = schedule.tasks
            .where((task) => task.status == ProjectScheduleTaskStatus.completed)
            .length,
        blockedTaskCount = schedule.tasks
            .where((task) => task.status == ProjectScheduleTaskStatus.blocked)
            .length;

  final ProjectScheduleId id;
  final ProjectId projectId;
  final ProjectScheduleRevision revision;
  final String? name;
  final String? calendarId;
  final int taskCount;
  final int completedTaskCount;
  final int blockedTaskCount;
}

/// Immutable task projection intended for lists, tables and Gantt adapters.
final class ProjectScheduleTaskSummary {
  ProjectScheduleTaskSummary.fromTask(ProjectScheduleTask task)
      : id = task.id,
        revision = task.revision,
        title = task.title,
        description = task.description,
        kind = task.kind,
        plannedStart = task.plannedStart,
        plannedFinish = task.plannedFinish,
        status = task.status,
        progressBasisPoints = task.progressBasisPoints,
        priority = task.priority,
        parentTaskId = task.parentTaskId,
        assigneeReferences = List.unmodifiable(task.assigneeReferences);

  final ProjectScheduleTaskId id;
  final ProjectScheduleTaskRevision revision;
  final String title;
  final String? description;
  final ProjectScheduleTaskKind kind;
  final ProjectCalendarDate? plannedStart;
  final ProjectCalendarDate? plannedFinish;
  final ProjectScheduleTaskStatus status;
  final int progressBasisPoints;
  final ProjectScheduleTaskPriority priority;
  final ProjectScheduleTaskId? parentTaskId;
  final List<ProjectScheduleAssigneeReference> assigneeReferences;
}
