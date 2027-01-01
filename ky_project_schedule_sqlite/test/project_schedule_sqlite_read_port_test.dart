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
        tenant_id TEXT NOT NULL, workspace_id TEXT NOT NULL,
        project_id TEXT NOT NULL, schedule_id TEXT NOT NULL,
        revision TEXT NOT NULL, payload_version INTEGER NOT NULL,
        payload_json TEXT NOT NULL,
        PRIMARY KEY (tenant_id, workspace_id, project_id, schedule_id)
      )
    ''');
    schedule = ProjectSchedule(
      id: ProjectScheduleId('schedule-1'),
      projectId: ProjectId('project-1'),
      revision: ProjectScheduleRevision('rev-A'),
    );
    database.execute(
      'INSERT INTO alhambra_project_schedule '
      '(tenant_id, workspace_id, project_id, schedule_id, revision, payload_version, payload_json) '
      'VALUES (?, ?, ?, ?, ?, ?, ?)',
      ['tenant-a', 'workspace-a', 'project-1', 'schedule-1', 'rev-A', 1,
       const ProjectScheduleSqliteCodec().encode(schedule)],
    );
  });

  tearDown(() => database.dispose());

  test('reads only rows in trusted tenant and workspace scope', () async {
    final port = ProjectScheduleSqliteReadPort(
      database: database,
      scope: ProjectScheduleSqliteScope(tenantId: 'tenant-a', workspaceId: 'workspace-a', principalId: 'user-a'),
      authorizeRead: ({required scope, required projectId}) async => true,
    );
    final found = await port.getSchedule(projectId: ProjectId('project-1'), scheduleId: ProjectScheduleId('schedule-1'));
    expect(found?.id, schedule.id);

    // Shadow rows use the same Project and schedule selectors but belong to
    // different trusted tenant/workspace partitions. The primary session must
    // continue to resolve only its own revision.
    final tenantShadow = ProjectSchedule(
      id: ProjectScheduleId('schedule-1'),
      projectId: ProjectId('project-1'),
      revision: ProjectScheduleRevision('rev-tenant-shadow'),
    );
    final workspaceShadow = ProjectSchedule(
      id: ProjectScheduleId('schedule-1'),
      projectId: ProjectId('project-1'),
      revision: ProjectScheduleRevision('rev-workspace-shadow'),
    );
    for (final row in [
      ['tenant-b', 'workspace-a', tenantShadow],
      ['tenant-a', 'workspace-b', workspaceShadow],
    ]) {
      database.execute(
        'INSERT INTO alhambra_project_schedule '
        '(tenant_id, workspace_id, project_id, schedule_id, revision, payload_version, payload_json) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)',
        [
          row[0],
          row[1],
          'project-1',
          'schedule-1',
          (row[2] as ProjectSchedule).revision.value,
          1,
          const ProjectScheduleSqliteCodec().encode(row[2] as ProjectSchedule),
        ],
      );
    }
    final primaryAfterShadows = await port.getSchedule(
      projectId: ProjectId('project-1'),
      scheduleId: ProjectScheduleId('schedule-1'),
    );
    expect(primaryAfterShadows?.revision.value, 'rev-A');

    final otherTenant = ProjectScheduleSqliteReadPort(
      database: database,
      scope: ProjectScheduleSqliteScope(
        tenantId: 'tenant-b',
        workspaceId: 'workspace-a',
        principalId: 'user-b',
      ),
      authorizeRead: ({required scope, required projectId}) async => true,
    );
    final otherWorkspace = ProjectScheduleSqliteReadPort(
      database: database,
      scope: ProjectScheduleSqliteScope(
        tenantId: 'tenant-a',
        workspaceId: 'workspace-b',
        principalId: 'user-c',
      ),
      authorizeRead: ({required scope, required projectId}) async => true,
    );
    expect(
      (await otherTenant.getSchedule(
        projectId: ProjectId('project-1'),
        scheduleId: ProjectScheduleId('schedule-1'),
      ))?.revision.value,
      'rev-tenant-shadow',
    );
    expect(
      (await otherWorkspace.getSchedule(
        projectId: ProjectId('project-1'),
        scheduleId: ProjectScheduleId('schedule-1'),
      ))?.revision.value,
      'rev-workspace-shadow',
    );
  });

  test('authorization denial is not distinguishable from missing schedule', () async {
    final port = ProjectScheduleSqliteReadPort(
      database: database,
      scope: ProjectScheduleSqliteScope(tenantId: 'tenant-a', workspaceId: 'workspace-a', principalId: 'user-a'),
      authorizeRead: ({required scope, required projectId}) async => false,
    );
    expect(await port.getSchedule(projectId: ProjectId('project-1'), scheduleId: ProjectScheduleId('schedule-1')), isNull);
    expect(await port.listSchedules(projectId: ProjectId('project-1')), isEmpty);
  });
}
