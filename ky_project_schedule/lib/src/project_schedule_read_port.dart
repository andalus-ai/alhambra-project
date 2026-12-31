import 'project_schedule_id.dart';
import 'project_schedule_read_models.dart';
import 'project_schedule_read_result.dart';
import 'project_schedule_task_query.dart';

/// Host-implemented read boundary for generic Project Schedule data.
///
/// Implementations must enforce authenticated tenant/workspace/principal scope
/// independently of query identifiers. They must return deterministic task
/// ordering, apply filters before [ProjectScheduleTaskQuery.limit], and map
/// storage failures to stable result codes rather than throwing backend errors.
abstract interface class ProjectScheduleReadPort {
  Future<ProjectScheduleReadResult<ProjectScheduleSummary>> getSchedule({
    required ProjectScheduleId scheduleId,
  });

  Future<ProjectScheduleReadResult<List<ProjectScheduleTaskSummary>>> listTasks({
    required ProjectScheduleTaskQuery query,
  });
}
