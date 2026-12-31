import 'dart:convert';

import 'project_schedule_command.dart';

/// Produces the versioned, deterministic representation used for idempotency.
///
/// The command ID and idempotency key are deliberately excluded: they identify
/// the attempt and retry slot, not the semantic command content. Hosts should
/// hash or otherwise index this representation using their own approved
/// algorithm and scope the key to authenticated tenant/workspace context.
abstract final class ProjectScheduleCommandCanonicalizer {
  /// Canonical JSON for the M43 command format (version 1).
  ///
  /// Map keys are emitted in the explicit insertion order below. Values use
  /// only JSON primitives and canonical Project Schedule value encodings.
  /// Changing field names, enum spellings, date encoding or field semantics
  /// requires a new canonical format version.
  static String canonicalize(ProjectScheduleCommand command) {
    final fields = <String, Object?>{
      'formatVersion': 1,
      'projectId': command.projectId.value,
      'scheduleId': command.scheduleId.value,
      'expectedScheduleRevision': command.expectedScheduleRevision.value,
    };

    switch (command) {
      case SetProjectScheduleTaskProgress():
        fields
          ..['type'] = 'setTaskProgress'
          ..['taskId'] = command.taskId.value
          ..['expectedTaskRevision'] = command.expectedTaskRevision.value
          ..['progressBasisPoints'] = command.progressBasisPoints;
      case SetProjectScheduleTaskStatus():
        fields
          ..['type'] = 'setTaskStatus'
          ..['taskId'] = command.taskId.value
          ..['expectedTaskRevision'] = command.expectedTaskRevision.value
          ..['status'] = command.status.name;
      case SetProjectScheduleTaskDates():
        fields
          ..['type'] = 'setTaskDates'
          ..['taskId'] = command.taskId.value
          ..['expectedTaskRevision'] = command.expectedTaskRevision.value
          ..['plannedStart'] = command.plannedStart?.toString()
          ..['plannedFinish'] = command.plannedFinish?.toString();
      case AddProjectScheduleDependency():
        fields
          ..['type'] = 'addDependency'
          ..['predecessorTaskId'] =
              command.dependency.predecessorTaskId.value
          ..['successorTaskId'] = command.dependency.successorTaskId.value;
      case RemoveProjectScheduleDependency():
        fields
          ..['type'] = 'removeDependency'
          ..['predecessorTaskId'] =
              command.dependency.predecessorTaskId.value
          ..['successorTaskId'] = command.dependency.successorTaskId.value;
    }

    return jsonEncode(fields);
  }
}
