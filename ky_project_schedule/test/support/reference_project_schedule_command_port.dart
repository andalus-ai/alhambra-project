import 'package:ky_project_schedule/ky_project_schedule.dart';

/// Test-only reference adapter for the M45 command contract.
///
/// It intentionally supports task-progress commands only. State is volatile,
/// single-isolate and process-local; this is not a production transaction
/// manager, durable idempotency store, authorization implementation or
/// concurrency strategy for multiple isolates/processes.
final class ReferenceProjectScheduleCommandPort
    implements ProjectScheduleCommandPort {
  ReferenceProjectScheduleCommandPort(ProjectSchedule initialSchedule)
      : _schedule = initialSchedule;

  ProjectSchedule _schedule;
  final Map<Object, Map<String, _CommittedCommand>> _committedByScope =
      Map<Object, Map<String, _CommittedCommand>>.identity();

  bool failNextCommit = false;

  ProjectSchedule get schedule => _schedule;

  @override
  Future<ProjectScheduleCommandResult> execute({
    required ProjectScheduleCommandExecutionContext context,
    required ProjectScheduleCommand command,
  }) {
    return Future.sync(() {
      final scope = context.authenticatedScope.opaqueScopeHandle;
      final scopedCommands = _committedByScope.putIfAbsent(
        scope,
        () => <String, _CommittedCommand>{},
      );
      final key = command.idempotencyKey.value;
      final canonical = ProjectScheduleCommandCanonicalizer.canonicalize(
        command,
      );

      final committed = scopedCommands[key];
      if (committed != null) {
        if (committed.canonicalCommand != canonical) {
          return const ProjectScheduleCommandIdempotencyConflict();
        }
        return ProjectScheduleCommandApplied(
          scheduleRevision: committed.result.scheduleRevision,
          taskRevision: committed.result.taskRevision,
          replayed: true,
        );
      }

      if (command is! SetProjectScheduleTaskProgress) {
        return const ProjectScheduleCommandRejected(
          ProjectScheduleCommandFailureCode.invalidCommand,
        );
      }
      if (command.projectId != _schedule.projectId ||
          command.scheduleId != _schedule.id) {
        return const ProjectScheduleCommandNotFound();
      }

      final taskIndex = _schedule.tasks.indexWhere(
        (task) => task.id == command.taskId,
      );
      if (taskIndex < 0) {
        return const ProjectScheduleCommandNotFound();
      }

      final task = _schedule.tasks[taskIndex];
      if (command.expectedScheduleRevision != _schedule.revision ||
          command.expectedTaskRevision != task.revision) {
        return ProjectScheduleCommandRevisionConflict(
          expectedScheduleRevision: command.expectedScheduleRevision,
          actualScheduleRevision: _schedule.revision,
          expectedTaskRevision: command.expectedTaskRevision,
          actualTaskRevision: task.revision,
        );
      }

      final nextScheduleRevision = ProjectScheduleRevision(
        _nextRevision(_schedule.revision.value),
      );
      final nextTaskRevision = ProjectScheduleTaskRevision(
        _nextRevision(task.revision.value),
      );
      final nextTask = ProjectScheduleTask(
        id: task.id,
        title: task.title,
        description: task.description,
        revision: nextTaskRevision,
        kind: task.kind,
        plannedStart: task.plannedStart,
        plannedFinish: task.plannedFinish,
        status: task.status,
        progressBasisPoints: command.progressBasisPoints,
        priority: task.priority,
        parentTaskId: task.parentTaskId,
        assigneeReferences: task.assigneeReferences,
      );
      final nextTasks = [..._schedule.tasks]..[taskIndex] = nextTask;
      final nextSchedule = ProjectSchedule(
        id: _schedule.id,
        projectId: _schedule.projectId,
        revision: nextScheduleRevision,
        tasks: nextTasks,
        dependencies: _schedule.dependencies,
        name: _schedule.name,
        calendarId: _schedule.calendarId,
      );
      final applied = ProjectScheduleCommandApplied(
        scheduleRevision: nextScheduleRevision,
        taskRevision: nextTaskRevision,
      );

      if (failNextCommit) {
        failNextCommit = false;
        return const ProjectScheduleCommandFailed(
          ProjectScheduleCommandFailureCode.unavailable,
        );
      }

      // Publish the aggregate and idempotency result together in this
      // synchronous, single-isolate reference implementation.
      _schedule = nextSchedule;
      scopedCommands[key] = _CommittedCommand(canonical, applied);
      return applied;
    });
  }

  static String _nextRevision(String current) {
    final parsed = int.tryParse(current);
    if (parsed == null) {
      throw StateError(
        'Reference adapter requires numeric test revisions; got "$current".',
      );
    }
    return (parsed + 1).toString();
  }
}

final class _CommittedCommand {
  const _CommittedCommand(this.canonicalCommand, this.result);

  final String canonicalCommand;
  final ProjectScheduleCommandApplied result;
}
