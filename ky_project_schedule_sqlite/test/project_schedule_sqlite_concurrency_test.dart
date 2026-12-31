import 'dart:async';
import 'dart:io';

import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';
import 'package:ky_project_schedule_sqlite/ky_project_schedule_sqlite.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  test('two SQLite connections serialize writers and reject stale CAS', () async {
    final directory =
        await Directory.systemTemp.createTemp('project-schedule-cas-');
    final path = '${directory.path}/schedule.sqlite';
    final firstDatabase = sqlite3.open(path);
    final secondDatabase = sqlite3.open(path);

    try {
      _createSchema(firstDatabase);
      final scope = ProjectScheduleSqliteScope(
        tenantId: 'tenant-a',
        workspaceId: 'workspace-a',
        principalId: 'principal-a',
      );
      var initialRevision = 0;
      final seedPort = ProjectScheduleSqliteCommandPort(
        database: firstDatabase,
        scope: scope,
        authorizeCommand: ({required scope, required command}) async => true,
        nextRevision: ({required current, required command}) =>
            'seed-${++initialRevision}',
        newId: () => 'seed-id-${initialRevision++}',
        clock: () => DateTime.utc(2026, 12, 31),
      );
      final created = await seedPort.execute(
        CreateProjectSchedule(
          idempotencyKey: 'seed-schedule',
          schedule: ProjectSchedule(
            id: ProjectScheduleId('schedule-1'),
            projectId: ProjectId('project-1'),
            revision: ProjectScheduleRevision('ignored'),
          ),
        ),
      );
      expect(created, isA<ProjectScheduleCommandApplied>());
      final expectedRevision =
          (created as ProjectScheduleCommandApplied).schedule.revision;

      final bothAuthorized = Completer<void>();
      var authorizationCount = 0;

      Future<bool> synchronizedAuthorization({
        required ProjectScheduleSqliteScope scope,
        required ProjectScheduleCommand command,
      }) async {
        authorizationCount++;
        if (authorizationCount == 2 && !bothAuthorized.isCompleted) {
          bothAuthorized.complete();
        }
        await bothAuthorized.future;
        return true;
      }

      ProjectScheduleSqliteCommandPort writer(
        Database database,
        String writerId,
      ) {
        var id = 0;
        return ProjectScheduleSqliteCommandPort(
          database: database,
          scope: scope,
          authorizeCommand: synchronizedAuthorization,
          nextRevision: ({required current, required command}) =>
              'revision-$writerId',
          newId: () => '$writerId-${++id}',
          clock: () => DateTime.utc(2026, 12, 31),
        );
      }

      final writerA = writer(firstDatabase, 'a');
      final writerB = writer(secondDatabase, 'b');
      final results = await Future.wait([
        writerA.execute(
          PutProjectScheduleTask(
            idempotencyKey: 'writer-a',
            scheduleId: ProjectScheduleId('schedule-1'),
            expectedRevision: expectedRevision,
            task: ProjectScheduleTask(
              id: ProjectScheduleTaskId('task-a'),
              title: 'Writer A',
              revision: ProjectScheduleTaskRevision('task-a-r1'),
            ),
          ),
        ),
        writerB.execute(
          PutProjectScheduleTask(
            idempotencyKey: 'writer-b',
            scheduleId: ProjectScheduleId('schedule-1'),
            expectedRevision: expectedRevision,
            task: ProjectScheduleTask(
              id: ProjectScheduleTaskId('task-b'),
              title: 'Writer B',
              revision: ProjectScheduleTaskRevision('task-b-r1'),
            ),
          ),
        ),
      ]);

      expect(
        results.whereType<ProjectScheduleCommandApplied>(),
        hasLength(1),
      );
      expect(
        results.whereType<ProjectScheduleCommandConflict>(),
        hasLength(1),
      );
      final rows = firstDatabase.select(
        'SELECT revision, payload_json FROM alhambra_project_schedule '
        'WHERE tenant_id = ? AND workspace_id = ? AND project_id = ? '
        'AND schedule_id = ?',
        ['tenant-a', 'workspace-a', 'project-1', 'schedule-1'],
      );
      expect(rows, hasLength(1));
      final stored = const ProjectScheduleSqliteCodec().decode(
        rows.single['payload_json'] as String,
      );
      expect(stored.tasks, hasLength(1));
      expect(
        firstDatabase.select('SELECT * FROM alhambra_project_schedule_audit'),
        hasLength(2),
      );
      expect(
        firstDatabase.select('SELECT * FROM alhambra_project_schedule_outbox'),
        hasLength(2),
      );
    } finally {
      firstDatabase.dispose();
      secondDatabase.dispose();
      await directory.delete(recursive: true);
    }
  });
}

void _createSchema(Database database) {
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
}
