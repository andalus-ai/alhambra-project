import 'project_calendar_date.dart';

/// Stable identifier for a task within a project schedule.
final class ProjectScheduleTaskId {
  ProjectScheduleTaskId(String value) : value = _validate(value);

  final String value;

  static String _validate(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, 'value', 'must not be empty');
    }
    return normalized;
  }

  @override
  bool operator ==(Object other) =>
      other is ProjectScheduleTaskId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}

/// Delivery state of one schedule task.
enum ProjectScheduleTaskStatus {
  notStarted,
  inProgress,
  completed,
  cancelled,
}

/// Relative urgency of a schedule task.
enum ProjectScheduleTaskPriority { low, normal, high, critical }

/// Immutable task data. Relationships are owned by ProjectSchedule.
final class ProjectScheduleTask {
  ProjectScheduleTask({
    required this.id,
    required String title,
    this.startDate,
    this.endDate,
    this.parentId,
    this.status = ProjectScheduleTaskStatus.notStarted,
    this.priority = ProjectScheduleTaskPriority.normal,
    this.progressPercent = 0,
  }) : title = _validateTitle(title) {
    if (!progressPercent.isFinite ||
        progressPercent < 0 ||
        progressPercent > 100) {
      throw ArgumentError.value(
        progressPercent,
        'progressPercent',
        'must be between 0 and 100',
      );
    }
    if (startDate != null &&
        endDate != null &&
        endDate! < startDate!) {
      throw ArgumentError.value(
        endDate,
        'endDate',
        'must be on or after startDate',
      );
    }
    if (status == ProjectScheduleTaskStatus.completed &&
        progressPercent != 100) {
      throw ArgumentError.value(
        progressPercent,
        'progressPercent',
        'completed tasks must have 100 percent progress',
      );
    }
    if (status == ProjectScheduleTaskStatus.notStarted &&
        progressPercent != 0) {
      throw ArgumentError.value(
        progressPercent,
        'progressPercent',
        'not-started tasks must have zero progress',
      );
    }
  }

  final ProjectScheduleTaskId id;
  final String title;
  final ProjectCalendarDate? startDate;
  final ProjectCalendarDate? endDate;
  final ProjectScheduleTaskId? parentId;
  final ProjectScheduleTaskStatus status;
  final ProjectScheduleTaskPriority priority;
  final double progressPercent;

  static String _validateTitle(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, 'title', 'must not be empty');
    }
    return normalized;
  }

  ProjectScheduleTask copyWith({
    String? title,
    ProjectCalendarDate? startDate,
    bool clearStartDate = false,
    ProjectCalendarDate? endDate,
    bool clearEndDate = false,
    ProjectScheduleTaskId? parentId,
    bool clearParent = false,
    ProjectScheduleTaskStatus? status,
    ProjectScheduleTaskPriority? priority,
    double? progressPercent,
  }) {
    return ProjectScheduleTask(
      id: id,
      title: title ?? this.title,
      startDate: clearStartDate ? null : startDate ?? this.startDate,
      endDate: clearEndDate ? null : endDate ?? this.endDate,
      parentId: clearParent ? null : parentId ?? this.parentId,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      progressPercent: progressPercent ?? this.progressPercent,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ProjectScheduleTask &&
      id == other.id &&
      title == other.title &&
      startDate == other.startDate &&
      endDate == other.endDate &&
      parentId == other.parentId &&
      status == other.status &&
      priority == other.priority &&
      progressPercent == other.progressPercent;

  @override
  int get hashCode => Object.hash(
        id,
        title,
        startDate,
        endDate,
        parentId,
        status,
        priority,
        progressPercent,
      );
}
