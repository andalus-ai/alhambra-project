import 'package:ky_project_core/ky_project_core.dart';

import 'project_schedule.dart';
import 'project_schedule_command.dart';
import 'project_schedule_command_result.dart';
import 'project_schedule_id.dart';

/// Read-only schedule queries bound to one trusted host session.
///
/// Implementations must apply tenant/workspace predicates in the actual
/// backend query and authorize every operation. ProjectId is a domain
/// selector, not proof of access.
abstract interface class ProjectScheduleReadPort {
  Future<ProjectSchedule?> getSchedule({
    required ProjectId projectId,
    required ProjectScheduleId scheduleId,
  });

  Future<List<ProjectSchedule>> listSchedules({
    required ProjectId projectId,
  });
}

/// Mutation boundary for the generic schedule capability.
///
/// Implementations own authorization, trusted scope, revision allocation,
/// idempotency retention, transactional persistence and audit/outbox writes.
/// A successful result must contain the committed schedule snapshot.
abstract interface class ProjectScheduleCommandPort {
  Future<ProjectScheduleCommandResult> execute(
    ProjectScheduleCommand command,
  );
}
