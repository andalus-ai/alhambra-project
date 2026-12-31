import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';
import 'package:ky_project_schedule_sqlite/ky_project_schedule_sqlite.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  late Database database;
  late int generatedId;
  late int generatedRevision;

  setUp(() {
    database = sqlite3.openInMemory();
    generatedId = 0;
    generatedRevision = 0;
    database.execute('''
      CREATE TABLE alhambra_project_schedule (
        tenant_id TEXT NOT NULL, workspace_id TEXT NOT NULL,
        project_id TEXT NOT NULL, schedule_id TEXT NOT NULL,
        revision TEXT NOT NULL, payload_version INTEGER NOT NULL,
        payload_json TEXT NOT NULL, created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        PRIMARY KEY (tenant_id, workspace_id, project_id, schedule_id)
      )
    ''');
    database.execute('''
      CREATE TABLE alhambra_project_schedule_idempotency (
        tenant_id TEXT NOT NULL, workspace_id TEXT NOT NULL,
        principal_id TEXT NOT NULL, idempotency_key TEXT NOT NULL,
        command_fingerprint TEXT NOT NULL, outcome_version INTEGER NOT NULL,
        outcome_json TEXT NOT NULL, created_at TEXT NOT NULL,
        PRIMARY KEY (tenant_id, workspace_id, principal_id, idempotency_key)
      )
    ''');
    database.execute('''
      CREATE TABLE alhambra_project_schedule_audit (
        audit_id TEXT PRIMARY KEY, tenant_id TEXT NOT NULL,
        workspace_id TEXT NOT NULL, project_id TEXT NOT NULL,
        schedule_id TEXT NOT NULL, principal_id TEXT NOT NULL,
        action TEXT NOT NULL, revision_before TEXT, revision_after TEXT NOT NULL,
        occurred_at TEXT NOT NULL, payload_json TEXT NOT NULL
      )
    ''');
    database.execute('''
      CREATE TABLE alhambra_project_schedule_outbox (
        outbox_id TEXT PRIMARY KEY, tenant_id TEXT NOT NULL,
        workspace_id TEXT NOT NULL, project_id TEXT NOT NULL,
        schedule_id TEXT NOT NULL, event_type TEXT NOT NULL,
        event_version INTEGER NOT NULL, payload_json TEXT NOT NULL,
        occurred_at TEXT NOT NULL, available_at TEXT NOT NULL,
        published_at TEXT, attempts INTEGER NOT NULL DEFAULT 0,
        last_error_code TEXT
      )
    ''');
  });

  tearDown(() => database.dispose());

  ProjectScheduleSqliteCommandPort port({bool allowed = true}) =>
      ProjectScheduleSqliteCommandPort(
        database: database,
        scope: ProjectScheduleSqliteScope(
          tenantId: 'tenant-a',
          workspaceId: 'workspace-a',
          principalId: 'principal-a',
        ),
        authorizeCommand: ({required scope, required command}) async => allowed,
        nextRevision: ({required current, required command}) =>
            'rev-${++generatedRevision}',
        newId: () => 'id-${++generatedId}',
        clock: () => DateTime.utc(2026, 12, 31),
      );

  ProjectSchedule emptySchedule() => ProjectSchedule(
    id: ProjectScheduleId('schedule-1'),
    projectId: ProjectId('project-1'),
    revision: ProjectScheduleRevision('untrusted-initial-revision'),
  );

  test('authorization denial happens before database access', () async {
    final denied = ProjectScheduleSqliteCommandPort(
      database: database,
      scope: ProjectScheduleSqliteScope(
        tenantId: 'tenant-a',
        workspaceId: 'workspace-a',
        principalId: 'principal-a',
      ),
      authorizeCommand: ({required scope, required command}) async => false,
      nextRevision: ({required current, required command}) => 'rev-1',
      newId: () => 'id-1',
      clock: () => DateTime.utc(2026, 12, 31),
    );

    final result = await denied.execute(
      CreateProjectSchedule(
        idempotencyKey: 'create-1',
        schedule: emptySchedule(),
      ),
    );
    expect(result, isA<ProjectScheduleCommandNotFound>());
    expect(database.select('SELECT * FROM alhambra_project_schedule'), isEmpty);
  });

  test('create is atomic and identical idempotent replay returns same revision',
      () async {
    final command = CreateProjectSchedule(
      idempotencyKey: 'create-1',
      schedule: emptySchedule(),
    );
    final adapter = port();

    final first = await adapter.execute(command);
    final replay = await adapter.execute(command);

    expect(first, isA<ProjectScheduleCommandApplied>());
    expect(replay, isA<ProjectScheduleCommandApplied>());
    final firstSchedule = (first as ProjectScheduleCommandApplied).schedule;
    final replaySchedule = (replay as ProjectScheduleCommandApplied).schedule;
    expect(firstSchedule.revision.value, 'rev-1');
    expect(replaySchedule.revision, firstSchedule.revision);
    expect(database.select('SELECT * FROM alhambra_project_schedule'), hasLength(1));
    expect(database.select('SELECT * FROM alhambra_project_schedule_audit'), hasLength(1));
    expect(database.select('SELECT * FROM alhambra_project_schedule_outbox'), hasLength(1));
    expect(database.select('SELECT * FROM alhambra_project_schedule_idempotency'), hasLength(1));
  });

  test('same idempotency key with different payload is rejected', () async {
    final adapter = port();
    await adapter.execute(CreateProjectSchedule(
      idempotencyKey: 'create-1',
      schedule: emptySchedule(),
    ));

    final conflicting = ProjectSchedule(
      id: ProjectScheduleId('schedule-2'),
      projectId: ProjectId('project-1'),
      revision: ProjectScheduleRevision('ignored'),
      name: 'different payload',
    );
    final result = await adapter.execute(CreateProjectSchedule(
      idempotencyKey: 'create-1',
      schedule: conflicting,
    ));

    expect(result, isA<ProjectScheduleCommandRejected>());
    expect((result as ProjectScheduleCommandRejected).code, 'idempotency_key_reused');
    expect(database.select('SELECT * FROM alhambra_project_schedule'), hasLength(1));
  });

  test('stale revision returns conflict without changing the aggregate', () async {
    final adapter = port();
    await adapter.execute(CreateProjectSchedule(
      idempotencyKey: 'create-1',
      schedule: emptySchedule(),
    ));

    final result = await adapter.execute(PutProjectScheduleTask(
      idempotencyKey: 'stale-1',
      scheduleId: ProjectScheduleId('schedule-1'),
      expectedRevision: ProjectScheduleRevision('stale'),
      task: ProjectScheduleTask(
        id: ProjectScheduleTaskId('task-1'),
        title: 'Task',
        revision: ProjectScheduleTaskRevision('task-rev-1'),
      ),
    ));

    expect(result, isA<ProjectScheduleCommandConflict>());
    expect(database.select('SELECT * FROM alhambra_project_schedule_audit'), hasLength(1));
    expect(database.select('SELECT * FROM alhambra_project_schedule_outbox'), hasLength(1));
  });
}
