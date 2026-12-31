import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';
import 'package:ky_project_schedule_sqlite/ky_project_schedule_sqlite.dart';
import 'package:ky_project_schedule_testkit/ky_project_schedule_testkit.dart';
import 'package:sqlite3/sqlite3.dart';

/// Real in-memory SQLite fixture for the shared adapter contract suite.
///
/// It executes the same SQL tables and adapter ports used by a host
/// integration. The fixture is deterministic and isolated per test; it is
/// conformance evidence, not a substitute for production-host authorization.
final class SqliteProjectScheduleContractFixture
    implements ProjectSchedulePortContractFixture {
  SqliteProjectScheduleContractFixture() {
    _database = sqlite3.openInMemory();
    _createSchema();
    _primaryScope = ProjectScheduleSqliteScope(
      tenantId: 'tenant-primary',
      workspaceId: 'workspace-primary',
      principalId: 'principal-primary',
    );
    _secondaryScope = ProjectScheduleSqliteScope(
      tenantId: 'tenant-primary',
      workspaceId: 'workspace-primary',
      principalId: 'principal-secondary',
    );
    primaryReadPort = ProjectScheduleSqliteReadPort(
      database: _database,
      scope: _primaryScope,
      authorizeRead: ({required scope, required projectId}) async =>
          projectId == primaryProjectId.value,
    );
    secondaryReadPort = ProjectScheduleSqliteReadPort(
      database: _database,
      scope: _secondaryScope,
      authorizeRead: ({required scope, required projectId}) async =>
          projectId == secondaryProjectId.value,
    );
    _commandPort = _newCommandPort();
  }

  late final Database _database;
  late final ProjectScheduleSqliteScope _primaryScope;
  late final ProjectScheduleSqliteScope _secondaryScope;
  late final ProjectScheduleSqliteCommandPort _commandPort;
  int _id = 0;
  int _revision = 0;
  int _clockCall = 0;
  int? _failOutboxClockCall;

  @override
  final ProjectId primaryProjectId = ProjectId('project-primary');

  @override
  final ProjectId secondaryProjectId = ProjectId('project-secondary');

  @override
  final ProjectScheduleId existingScheduleId =
      ProjectScheduleId('schedule-existing');

  @override
  late final ProjectScheduleReadPort primaryReadPort;

  @override
  late final ProjectScheduleReadPort secondaryReadPort;

  @override
  ProjectScheduleCommandPort get commandPort => _commandPort;

  @override
  late final ProjectScheduleCommand idempotentCreateCommand =
      CreateProjectSchedule(
    idempotencyKey: 'contract-idempotent-create',
    schedule: ProjectSchedule(
      id: ProjectScheduleId('schedule-idempotent'),
      projectId: primaryProjectId,
      revision: ProjectScheduleRevision('client-value-ignored'),
      name: 'Idempotent fixture schedule',
    ),
  );

  @override
  late final ProjectScheduleCommand conflictingIdempotencyCommand =
      CreateProjectSchedule(
    idempotencyKey: 'contract-idempotent-create',
    schedule: ProjectSchedule(
      id: ProjectScheduleId('schedule-conflicting'),
      projectId: primaryProjectId,
      revision: ProjectScheduleRevision('another-client-value'),
      name: 'Different payload',
    ),
  );

  @override
  late final ProjectScheduleCommand staleRevisionCommand =
      PutProjectScheduleTask(
    idempotencyKey: 'contract-stale-revision',
    scheduleId: existingScheduleId,
    expectedRevision: ProjectScheduleRevision('stale-revision'),
    task: ProjectScheduleTask(
      id: ProjectScheduleTaskId('task-stale'),
      title: 'Stale mutation',
      revision: ProjectScheduleTaskRevision('task-revision-stale'),
    ),
  );

  @override
  late final ProjectScheduleCommand auditedMutationCommand =
      PutProjectScheduleTask(
    idempotencyKey: 'contract-audited-mutation',
    scheduleId: existingScheduleId,
    expectedRevision: ProjectScheduleRevision('fixture-revision-1'),
    task: ProjectScheduleTask(
      id: ProjectScheduleTaskId('task-audited'),
      title: 'Audited mutation',
      revision: ProjectScheduleTaskRevision('task-revision-audited'),
    ),
  );

  @override
  Future<void> initialize() async {
    final seeded = await _commandPort.execute(
      CreateProjectSchedule(
        idempotencyKey: 'fixture-seed',
        schedule: ProjectSchedule(
          id: existingScheduleId,
          projectId: primaryProjectId,
          revision: ProjectScheduleRevision('untrusted-seed-revision'),
          name: 'Existing schedule',
        ),
      ),
    );
    if (seeded is! ProjectScheduleCommandApplied ||
        seeded.schedule.revision.value != 'fixture-revision-1') {
      throw StateError('Failed to seed SQLite Project Schedule fixture');
    }
  }

  @override
  Future<int> committedAuditOutboxCount() async {
    final audit = _database.select(
      'SELECT COUNT(*) AS count FROM alhambra_project_schedule_audit',
    ).first['count'] as int;
    final outbox = _database.select(
      'SELECT COUNT(*) AS count FROM alhambra_project_schedule_outbox',
    ).first['count'] as int;
    if (audit != outbox) {
      throw StateError('Audit and outbox rows are not transactionally paired');
    }
    return audit;
  }

  @override
  Future<void> failNextCommandCommit() async {
    _failOutboxClockCall = _clockCall + 2;
    _database.execute('''
      CREATE TRIGGER fail_one_project_schedule_outbox
      BEFORE INSERT ON alhambra_project_schedule_outbox
      WHEN NEW.occurred_at = '2020-01-01T00:00:00.000Z'
      BEGIN
        SELECT RAISE(ABORT, 'injected outbox failure');
      END
    ''');
  }

  ProjectScheduleSqliteCommandPort _newCommandPort() =>
      ProjectScheduleSqliteCommandPort(
        database: _database,
        scope: _primaryScope,
        authorizeCommand: ({required scope, required command}) async => true,
        nextRevision: ({required current, required command}) =>
            'fixture-revision-${++_revision}',
        newId: () => 'fixture-id-${++_id}',
        clock: _clock,
      );

  DateTime _clock() {
    _clockCall++;
    if (_clockCall == _failOutboxClockCall) {
      return DateTime.utc(2020);
    }
    return DateTime.utc(2026, 12, 31).add(Duration(seconds: _clockCall));
  }

  void _createSchema() {
    _database.execute('''
      CREATE TABLE alhambra_project_schedule (
        tenant_id TEXT NOT NULL, workspace_id TEXT NOT NULL,
        project_id TEXT NOT NULL, schedule_id TEXT NOT NULL,
        revision TEXT NOT NULL, payload_version INTEGER NOT NULL,
        payload_json TEXT NOT NULL, created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        PRIMARY KEY (tenant_id, workspace_id, project_id, schedule_id)
      )
    ''');
    _database.execute('''
      CREATE TABLE alhambra_project_schedule_idempotency (
        tenant_id TEXT NOT NULL, workspace_id TEXT NOT NULL,
        principal_id TEXT NOT NULL, idempotency_key TEXT NOT NULL,
        command_fingerprint TEXT NOT NULL, outcome_version INTEGER NOT NULL,
        outcome_json TEXT NOT NULL, created_at TEXT NOT NULL,
        PRIMARY KEY (tenant_id, workspace_id, principal_id, idempotency_key)
      )
    ''');
    _database.execute('''
      CREATE TABLE alhambra_project_schedule_audit (
        audit_id TEXT PRIMARY KEY, tenant_id TEXT NOT NULL,
        workspace_id TEXT NOT NULL, project_id TEXT NOT NULL,
        schedule_id TEXT NOT NULL, principal_id TEXT NOT NULL,
        action TEXT NOT NULL, revision_before TEXT, revision_after TEXT NOT NULL,
        occurred_at TEXT NOT NULL, payload_json TEXT NOT NULL
      )
    ''');
    _database.execute('''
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
  }
}
