import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';
import 'package:sqlite3/sqlite3.dart';

import 'project_schedule_sqlite_codec.dart';
import 'project_schedule_sqlite_scope.dart';

const _table = 'alhambra_project_schedule';

/// SQLite-backed, session-bound read adapter for Project Schedules.
///
/// The host owns database lifecycle and creates scope from authenticated
/// identity. Authorization is evaluated before SQL access; every query is
/// constrained by tenant, workspace and Project identifiers.
final class ProjectScheduleSqliteReadPort implements ProjectScheduleReadPort {
  ProjectScheduleSqliteReadPort({
    required Database database,
    required ProjectScheduleSqliteScope scope,
    required ProjectScheduleReadAuthorizer authorizeRead,
    ProjectScheduleSqliteCodec codec = const ProjectScheduleSqliteCodec(),
  }) : _database = database,
       _scope = scope,
       _authorizeRead = authorizeRead,
       _codec = codec;

  final Database _database;
  final ProjectScheduleSqliteScope _scope;
  final ProjectScheduleReadAuthorizer _authorizeRead;
  final ProjectScheduleSqliteCodec _codec;

  @override
  Future<ProjectSchedule?> getSchedule({
    required ProjectId projectId,
    required ProjectScheduleId scheduleId,
  }) async {
    if (!await _authorizeRead(scope: _scope, projectId: projectId.value)) return null;
    final rows = _database.select(
      'SELECT project_id, schedule_id, revision, payload_version, payload_json '
      'FROM $_table WHERE tenant_id = ? AND workspace_id = ? '
      'AND project_id = ? AND schedule_id = ? LIMIT 1',
      [_scope.tenantId, _scope.workspaceId, projectId.value, scheduleId.value],
    );
    if (rows.isEmpty) return null;
    return _decodeRow(rows.first, projectId, scheduleId);
  }

  @override
  Future<List<ProjectSchedule>> listSchedules({required ProjectId projectId}) async {
    if (!await _authorizeRead(scope: _scope, projectId: projectId.value)) return const [];
    final rows = _database.select(
      'SELECT project_id, schedule_id, revision, payload_version, payload_json '
      'FROM $_table WHERE tenant_id = ? AND workspace_id = ? AND project_id = ? '
      'ORDER BY schedule_id COLLATE BINARY ASC',
      [_scope.tenantId, _scope.workspaceId, projectId.value],
    );
    return List<ProjectSchedule>.unmodifiable(
      rows.map((row) => _decodeRow(row, projectId, null)),
    );
  }

  ProjectSchedule _decodeRow(Row row, ProjectId requestedProject, ProjectScheduleId? requestedSchedule) {
    final projectId = row['project_id'];
    final scheduleId = row['schedule_id'];
    final revision = row['revision'];
    final payloadVersion = row['payload_version'];
    final payload = row['payload_json'];
    if (projectId is! String || scheduleId is! String || revision is! int ||
        payloadVersion is! int || payload is! String) {
      throw const FormatException('Malformed Project Schedule database row');
    }
    if (projectId != requestedProject.value ||
        (requestedSchedule != null && scheduleId != requestedSchedule.value)) {
      throw const FormatException('Project Schedule row identity mismatch');
    }
    if (payloadVersion != ProjectScheduleSqliteCodec.currentVersion) {
      throw FormatException('Unsupported Project Schedule row version: $payloadVersion');
    }
    final schedule = _codec.decode(payload);
    if (schedule.projectId != requestedProject ||
        schedule.id.value != scheduleId ||
        schedule.revision.value != revision.toString()) {
      throw const FormatException('Project Schedule payload/row identity mismatch');
    }
    return schedule;
  }
}
