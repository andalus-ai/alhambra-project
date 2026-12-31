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
  test('supports all task and dependency command variants', () async {
    final adapter = port();
    var result = await adapter.execute(CreateProjectSchedule(
      idempotencyKey: 'create-all',
      schedule: emptySchedule(),
    ));
    var revision = (result as ProjectScheduleCommandApplied).schedule.revision;

    final taskA = ProjectScheduleTask(
      id: ProjectScheduleTaskId('task-a'),
      title: 'Task A',
      revision: ProjectScheduleTaskRevision('task-a-r1'),
    );
    result = await adapter.execute(PutProjectScheduleTask(
      idempotencyKey: 'put-a',
      scheduleId: ProjectScheduleId('schedule-1'),
      expectedRevision: revision,
      task: taskA,
    ));
    revision = (result as ProjectScheduleCommandApplied).schedule.revision;

    final taskB = ProjectScheduleTask(
      id: ProjectScheduleTaskId('task-b'),
      title: 'Task B',
      revision: ProjectScheduleTaskRevision('task-b-r1'),
    );
    result = await adapter.execute(PutProjectScheduleTask(
      idempotencyKey: 'put-b',
      scheduleId: ProjectScheduleId('schedule-1'),
      expectedRevision: revision,
      task: taskB,
    ));
    revision = (result as ProjectScheduleCommandApplied).schedule.revision;

    final dependency = ProjectScheduleDependency(
      predecessorTaskId: taskA.id,
      successorTaskId: taskB.id,
    );
    result = await adapter.execute(AddProjectScheduleDependency(
      idempotencyKey: 'add-dependency',
      scheduleId: ProjectScheduleId('schedule-1'),
      expectedRevision: revision,
      dependency: dependency,
    ));
    revision = (result as ProjectScheduleCommandApplied).schedule.revision;

    result = await adapter.execute(RemoveProjectScheduleDependency(
      idempotencyKey: 'remove-dependency',
      scheduleId: ProjectScheduleId('schedule-1'),
      expectedRevision: revision,
      dependency: dependency,
    ));
    revision = (result as ProjectScheduleCommandApplied).schedule.revision;

    result = await adapter.execute(RemoveProjectScheduleTask(
      idempotencyKey: 'remove-b',
      scheduleId: ProjectScheduleId('schedule-1'),
      expectedRevision: revision,
      taskId: taskB.id,
    ));
    revision = (result as ProjectScheduleCommandApplied).schedule.revision;

    result = await adapter.execute(RemoveProjectScheduleTask(
      idempotencyKey: 'remove-a',
      scheduleId: ProjectScheduleId('schedule-1'),
      expectedRevision: revision,
      taskId: taskA.id,
    ));

    expect(result, isA<ProjectScheduleCommandApplied>());
    final finalSchedule = (result as ProjectScheduleCommandApplied).schedule;
    expect(finalSchedule.tasks, isEmpty);
    expect(finalSchedule.dependencies, isEmpty);
    expect(database.select('SELECT * FROM alhambra_project_schedule_audit'), hasLength(7));
    expect(database.select('SELECT * FROM alhambra_project_schedule_outbox'), hasLength(7));
  });

  test('outbox failure rolls back snapshot, audit and idempotency reservation',
      () async {
    final adapter = port();
    database.execute('''
      CREATE TRIGGER reject_schedule_outbox
      BEFORE INSERT ON alhambra_project_schedule_outbox
      BEGIN
        SELECT RAISE(ABORT, 'injected outbox failure');
      END
    ''');

    final command = CreateProjectSchedule(
      idempotencyKey: 'rollback-create',
      schedule: emptySchedule(),
    );
    await expectLater(adapter.execute(command), throwsA(anything));
    expect(database.select('SELECT * FROM alhambra_project_schedule'), isEmpty);
    expect(database.select('SELECT * FROM alhambra_project_schedule_audit'), isEmpty);
    expect(database.select('SELECT * FROM alhambra_project_schedule_idempotency'), isEmpty);

    database.execute('DROP TRIGGER reject_schedule_outbox');
    final retry = await adapter.execute(command);
    expect(retry, isA<ProjectScheduleCommandApplied>());
    expect(database.select('SELECT * FROM alhambra_project_schedule'), hasLength(1));
    expect(database.select('SELECT * FROM alhambra_project_schedule_audit'), hasLength(1));
    expect(database.select('SELECT * FROM alhambra_project_schedule_outbox'), hasLength(1));
    expect(database.select('SELECT * FROM alhambra_project_schedule_idempotency'), hasLength(1));
  });

}
