import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';
import 'package:ky_project_schedule_sqlite/ky_project_schedule_sqlite.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  late Database database;
  late ProjectSchedule schedule;

  setUp(() {
    database = sqlite3.openInMemory();
    database.execute('''
      CREATE TABLE alhambra_project_schedule (
        tenant_id TEXT NOT NULL,
        workspace_id TEXT NOT NULL,
        project_id TEXT NOT NULL,
        schedule_id TEXT NOT NULL,
        revision INTEGER NOT NULL,
        payload_version INTEGER NOT NULL,
        payload_json TEXT NOT NULL,
        PRIMARY KEY (tenant_id, workspace_id, project_id, schedule_id)
      )
    ''');
    schedule = ProjectSchedule(
      id: ProjectScheduleId('schedule-1'),
      projectId: ProjectId('project-1'),
      revision: ProjectScheduleRevision('1'),
    );
    database.execute(
      'INSERT INTO alhambra_project_schedule '
      '(tenant_id, workspace_id, project_id, schedule_id, revision, payload_version, payload_json) '
      'VALUES (?, ?, ?, ?, ?, ?, ?)',
      ['tenant-a', 'workspace-a', 'project-1', 'schedule-1', 1, 1,
       const ProjectScheduleSqliteCodec().encode(schedule)],
    );
  });

  tearDown(() => database.dispose());

  test('reads only rows in trusted tenant and workspace scope', () async {
    final port = ProjectScheduleSqliteReadPort(
      database: database,
      scope: ProjectScheduleSqliteScope(
        tenantId: 'tenant-a',
        workspaceId: 'workspace-a',
        principalId: 'user-a',
      ),
      authorizeRead: ({required scope, required projectId}) async => true,
    );
    final found = await port.getSchedule(
      projectId: ProjectId('project-1'),
      scheduleId: ProjectScheduleId('schedule-1'),
    );
    expect(found?.id, schedule.id);

    final otherScope = ProjectScheduleSqliteReadPort(
      database: database,
      scope: ProjectScheduleSqliteScope(
        tenantId: 'tenant-b',
        workspaceId: 'workspace-b',
        principalId: 'user-b',
      ),
      authorizeRead: ({required scope, required projectId}) async => true,
    );
    expect(await otherScope.getSchedule(
      projectId: ProjectId('project-1'),
      scheduleId: ProjectScheduleId('schedule-1'),
    ), isNull);
  });

  test('authorization denial is not distinguishable from missing schedule', () async {
    final port = ProjectScheduleSqliteReadPort(
      database: database,
      scope: ProjectScheduleSqliteScope(
        tenantId: 'tenant-a',
        workspaceId: 'workspace-a',
        principalId: 'user-a',
      ),
      authorizeRead: ({required scope, required projectId}) async => false,
    );
    expect(await port.getSchedule(
      projectId: ProjectId('project-1'),
      scheduleId: ProjectScheduleId('schedule-1'),
    ), isNull);
    expect(await port.listSchedules(projectId: ProjectId('project-1')), isEmpty);
  });
}
