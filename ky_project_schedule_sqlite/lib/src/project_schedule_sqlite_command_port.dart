import 'dart:convert';

import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';
import 'package:sqlite3/sqlite3.dart';

import 'project_schedule_sqlite_codec.dart';
import 'project_schedule_sqlite_scope.dart';

const _scheduleTable = 'alhambra_project_schedule';
const _idempotencyTable = 'alhambra_project_schedule_idempotency';
const _auditTable = 'alhambra_project_schedule_audit';
const _outboxTable = 'alhambra_project_schedule_outbox';

typedef ProjectScheduleCommandAuthorizer = Future<bool> Function({
  required ProjectScheduleSqliteScope scope,
  required ProjectScheduleCommand command,
});

typedef ProjectScheduleRevisionFactory = String Function({
  required ProjectSchedule? current,
  required ProjectScheduleCommand command,
});

typedef ProjectScheduleSqliteIdFactory = String Function();
typedef ProjectScheduleSqliteClock = DateTime Function();

/// SQLite command adapter. The database transaction contains the aggregate
/// snapshot, idempotency outcome, audit record and outbox event together.
///
/// The host supplies trusted identity, authorization, opaque revision/ID
/// generation and time. This adapter never trusts identity from a command.
final class ProjectScheduleSqliteCommandPort
    implements ProjectScheduleCommandPort {
  ProjectScheduleSqliteCommandPort({
    required Database database,
    required ProjectScheduleSqliteScope scope,
    required ProjectScheduleCommandAuthorizer authorizeCommand,
    required ProjectScheduleRevisionFactory nextRevision,
    required ProjectScheduleSqliteIdFactory newId,
    required ProjectScheduleSqliteClock clock,
    ProjectScheduleSqliteCodec codec = const ProjectScheduleSqliteCodec(),
  }) : _database = database,
       _scope = scope,
       _authorizeCommand = authorizeCommand,
       _nextRevision = nextRevision,
       _newId = newId,
       _clock = clock,
       _codec = codec;

  final Database _database;
  final ProjectScheduleSqliteScope _scope;
  final ProjectScheduleCommandAuthorizer _authorizeCommand;
  final ProjectScheduleRevisionFactory _nextRevision;
  final ProjectScheduleSqliteIdFactory _newId;
  final ProjectScheduleSqliteClock _clock;
  final ProjectScheduleSqliteCodec _codec;

  @override
  Future<ProjectScheduleCommandResult> execute(
    ProjectScheduleCommand command,
  ) async {
    // Authorization is deliberately evaluated before any SQL statement.
    // For existing schedules, the host authorizer receives the opaque schedule
    // selector and applies its own trusted resource policy.
    if (!await _authorizeCommand(scope: _scope, command: command)) {
      return const ProjectScheduleCommandNotFound();
    }
    final fingerprint = _fingerprint(command);
    _database.execute('BEGIN IMMEDIATE');
    try {
      final replay = _database.select(
        'SELECT command_fingerprint, outcome_version, outcome_json '
        'FROM $_idempotencyTable WHERE tenant_id = ? AND workspace_id = ? '
        'AND principal_id = ? AND idempotency_key = ? LIMIT 1',
        [
          _scope.tenantId,
          _scope.workspaceId,
          _scope.principalId,
          command.idempotencyKey.value,
        ],
      );
      if (replay.isNotEmpty) {
        final row = replay.first;
        if (row['command_fingerprint'] != fingerprint) {
          _database.execute('ROLLBACK');
          return const ProjectScheduleCommandRejected(
            'idempotency_key_reused',
          );
        }
        final version = row['outcome_version'];
        final json = row['outcome_json'];
        if (version != 1 || json is! String) {
          throw const FormatException('Invalid stored idempotency outcome');
        }
        final result = _decodeOutcome(json);
        _database.execute('COMMIT');
        return result;
      }

      // Resolve the schedule's Project only after idempotent replay has
      // been checked, and while the write transaction is held.
      final projectId = switch (command) {
        CreateProjectSchedule(:final schedule) => schedule.projectId.value,
        _ => _findProjectIdForSchedule(_scheduleId(command)),
      };
      if (projectId == null || projectId.isEmpty) {
        const result = ProjectScheduleCommandNotFound();
        _database.execute(
          'INSERT INTO $_idempotencyTable '
          '(tenant_id, workspace_id, principal_id, idempotency_key, '
          'command_fingerprint, outcome_version, outcome_json, created_at) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
          [
            _scope.tenantId,
            _scope.workspaceId,
            _scope.principalId,
            command.idempotencyKey.value,
            fingerprint,
            1,
            _encodeOutcome(result),
            _clock().toUtc().toIso8601String(),
          ],
        );
        _database.execute('COMMIT');
        return result;
      }
      final current = switch (command) {
        CreateProjectSchedule() => null,
        _ => _loadSchedule(projectId, _scheduleId(command)),
      };
      final result = _apply(command, current, projectId);
      if (result is ProjectScheduleCommandApplied) {
        _persistSchedule(result.schedule, current);
        final occurredAt = _clock().toUtc().toIso8601String();
        final scheduleId = result.schedule.id.value;
        _database.execute(
          'INSERT INTO $_auditTable '
          '(audit_id, tenant_id, workspace_id, project_id, schedule_id, '
          'principal_id, action, revision_before, revision_after, occurred_at, payload_json) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            _newId(),
            _scope.tenantId,
            _scope.workspaceId,
            projectId,
            scheduleId,
            _scope.principalId,
            command.runtimeType.toString(),
            current?.revision.value,
            result.schedule.revision.value,
            occurredAt,
            jsonEncode({'revision': result.schedule.revision.value}),
          ],
        );
        _database.execute(
          'INSERT INTO $_outboxTable '
          '(outbox_id, tenant_id, workspace_id, project_id, schedule_id, '
          'event_type, event_version, payload_json, occurred_at, available_at) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            _newId(),
            _scope.tenantId,
            _scope.workspaceId,
            projectId,
            scheduleId,
            'project_schedule.changed',
            1,
            jsonEncode({
              'projectId': projectId,
              'scheduleId': scheduleId,
              'revision': result.schedule.revision.value,
            }),
            occurredAt,
            occurredAt,
          ],
        );
      }
      _database.execute(
        'INSERT INTO $_idempotencyTable '
        '(tenant_id, workspace_id, principal_id, idempotency_key, '
        'command_fingerprint, outcome_version, outcome_json, created_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        [
          _scope.tenantId,
          _scope.workspaceId,
          _scope.principalId,
          command.idempotencyKey.value,
          fingerprint,
          1,
          _encodeOutcome(result),
          _clock().toUtc().toIso8601String(),
        ],
      );
      _database.execute('COMMIT');
      return result;
    } catch (_) {
      try {
        _database.execute('ROLLBACK');
      } on Object {
        // Preserve the original transaction failure.
      }
      rethrow;
    }
  }

  /// Resolves a schedule's Project using only the trusted tenant/workspace
  /// predicates. Authorization is still performed before mutation begins.
  String? _findProjectIdForSchedule(String scheduleId) {
    final rows = _database.select(
      'SELECT project_id FROM $_scheduleTable WHERE tenant_id = ? '
      'AND workspace_id = ? AND schedule_id = ? GROUP BY project_id LIMIT 2',
      [_scope.tenantId, _scope.workspaceId, scheduleId],
    );
    if (rows.length != 1) return null;
    final value = rows.first['project_id'];
    return value is String ? value : null;
  }

  ProjectSchedule? _loadSchedule(String projectId, String scheduleId) {
    final rows = _database.select(
      'SELECT project_id, schedule_id, revision, payload_version, payload_json '
      'FROM $_scheduleTable WHERE tenant_id = ? AND workspace_id = ? '
      'AND project_id = ? AND schedule_id = ? LIMIT 1',
      [_scope.tenantId, _scope.workspaceId, projectId, scheduleId],
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    if (row['payload_version'] != ProjectScheduleSqliteCodec.currentVersion ||
        row['payload_json'] is! String ||
        row['revision'] is! String) {
      throw const FormatException('Malformed Project Schedule row');
    }
    final schedule = _codec.decode(row['payload_json'] as String);
    if (schedule.projectId.value != projectId ||
        schedule.id.value != scheduleId ||
        schedule.revision.value != row['revision']) {
      throw const FormatException('Project Schedule row identity mismatch');
    }
    return schedule;
  }

  ProjectScheduleCommandResult _apply(
    ProjectScheduleCommand command,
    ProjectSchedule? current,
    String projectId,
  ) {
    if (command is CreateProjectSchedule) {
      final existing = _database.select(
        'SELECT 1 FROM $_scheduleTable WHERE tenant_id = ? '
        'AND workspace_id = ? AND schedule_id = ? LIMIT 1',
        [
          _scope.tenantId,
          _scope.workspaceId,
          command.schedule.id.value,
        ],
      );
      if (current != null || existing.isNotEmpty) {
        return const ProjectScheduleCommandRejected('schedule_already_exists');
      }
      final source = command.schedule;
      return ProjectScheduleCommandApplied(
        ProjectSchedule(
          id: source.id,
          projectId: source.projectId,
          revision: ProjectScheduleRevision(
            _nextRevision(current: null, command: command),
          ),
          name: source.name,
          calendarId: source.calendarId,
          tasks: source.tasks,
          dependencies: source.dependencies,
        ),
      );
    }
    if (current == null) return const ProjectScheduleCommandNotFound();
    final expected = switch (command) {
      PutProjectScheduleTask(:final expectedRevision) => expectedRevision,
      RemoveProjectScheduleTask(:final expectedRevision) => expectedRevision,
      AddProjectScheduleDependency(:final expectedRevision) => expectedRevision,
      RemoveProjectScheduleDependency(:final expectedRevision) => expectedRevision,
      _ => current.revision,
    };
    if (expected != current.revision) {
      return ProjectScheduleCommandConflict(
        scheduleId: current.id,
        currentRevision: current.revision,
      );
    }

    try {
      final tasks = [...current.tasks];
      final dependencies = [...current.dependencies];
      switch (command) {
        case PutProjectScheduleTask(:final task):
          tasks.removeWhere((item) => item.id == task.id);
          tasks.add(task);
        case RemoveProjectScheduleTask(:final taskId):
          if (!tasks.any((item) => item.id == taskId)) {
            return const ProjectScheduleCommandRejected('task_not_found');
          }
          tasks.removeWhere((item) => item.id == taskId);
        case AddProjectScheduleDependency(:final dependency):
          if (dependencies.contains(dependency)) {
            return const ProjectScheduleCommandRejected(
              'dependency_already_exists',
            );
          }
          dependencies.add(dependency);
        case RemoveProjectScheduleDependency(:final dependency):
          if (!dependencies.contains(dependency)) {
            return const ProjectScheduleCommandRejected(
              'dependency_not_found',
            );
          }
          dependencies.removeWhere((item) => item == dependency);
        case CreateProjectSchedule():
          throw StateError('unreachable');
      }
      return ProjectScheduleCommandApplied(
        ProjectSchedule(
          id: current.id,
          projectId: current.projectId,
          revision: ProjectScheduleRevision(
            _nextRevision(current: current, command: command),
          ),
          name: current.name,
          calendarId: current.calendarId,
          tasks: tasks,
          dependencies: dependencies,
        ),
      );
    } on ArgumentError {
      return const ProjectScheduleCommandRejected('schedule_validation_failed');
    }
  }

  void _persistSchedule(ProjectSchedule schedule, ProjectSchedule? current) {
    final now = _clock().toUtc().toIso8601String();
    if (current == null) {
      _database.execute(
        'INSERT INTO $_scheduleTable '
        '(tenant_id, workspace_id, project_id, schedule_id, revision, '
        'payload_version, payload_json, created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          _scope.tenantId,
          _scope.workspaceId,
          schedule.projectId.value,
          schedule.id.value,
          schedule.revision.value,
          ProjectScheduleSqliteCodec.currentVersion,
          _codec.encode(schedule),
          now,
          now,
        ],
      );
      return;
    }
    _database.execute(
      'UPDATE $_scheduleTable SET revision = ?, payload_version = ?, '
      'payload_json = ?, updated_at = ? WHERE tenant_id = ? AND workspace_id = ? '
      'AND project_id = ? AND schedule_id = ? AND revision = ?',
      [
        schedule.revision.value,
        ProjectScheduleSqliteCodec.currentVersion,
        _codec.encode(schedule),
        now,
        _scope.tenantId,
        _scope.workspaceId,
        schedule.projectId.value,
        schedule.id.value,
        current.revision.value,
      ],
    );
    if (_database.updatedRows != 1) {
      throw StateError('Project Schedule compare-and-swap failed');
    }
  }

  static String _scheduleId(ProjectScheduleCommand command) => switch (command) {
    CreateProjectSchedule(:final schedule) => schedule.id.value,
    PutProjectScheduleTask(:final scheduleId) => scheduleId.value,
    RemoveProjectScheduleTask(:final scheduleId) => scheduleId.value,
    AddProjectScheduleDependency(:final scheduleId) => scheduleId.value,
    RemoveProjectScheduleDependency(:final scheduleId) => scheduleId.value,
  };

  static String _fingerprint(ProjectScheduleCommand command) {
    final value = switch (command) {
      CreateProjectSchedule(:final schedule) => {
        'type': 'create',
        'schedule': const ProjectScheduleSqliteCodec().encode(schedule),
      },
      PutProjectScheduleTask(:final scheduleId, :final expectedRevision, :final task) => {
        'type': 'putTask',
        'scheduleId': scheduleId.value,
        'expectedRevision': expectedRevision.value,
        'task': {
          'id': task.id.value,
          'revision': task.revision.value,
          'title': task.title,
          'description': task.description,
          'kind': task.kind.name,
          'start': task.plannedStart?.toString(),
          'finish': task.plannedFinish?.toString(),
          'status': task.status.name,
          'progress': task.progressBasisPoints,
          'priority': task.priority.name,
          'parent': task.parentTaskId?.value,
          'assignees': task.assigneeReferences.map((a) => [a.referenceId, a.kind.name]).toList(),
        },
      },
      RemoveProjectScheduleTask(:final scheduleId, :final expectedRevision, :final taskId) => {
        'type': 'removeTask',
        'scheduleId': scheduleId.value,
        'expectedRevision': expectedRevision.value,
        'taskId': taskId.value,
      },
      AddProjectScheduleDependency(:final scheduleId, :final expectedRevision, :final dependency) => {
        'type': 'addDependency',
        'scheduleId': scheduleId.value,
        'expectedRevision': expectedRevision.value,
        'predecessor': dependency.predecessorTaskId.value,
        'successor': dependency.successorTaskId.value,
      },
      RemoveProjectScheduleDependency(:final scheduleId, :final expectedRevision, :final dependency) => {
        'type': 'removeDependency',
        'scheduleId': scheduleId.value,
        'expectedRevision': expectedRevision.value,
        'predecessor': dependency.predecessorTaskId.value,
        'successor': dependency.successorTaskId.value,
      },
    };
    return jsonEncode(value);
  }

  String _encodeOutcome(ProjectScheduleCommandResult result) => jsonEncode(
    switch (result) {
      ProjectScheduleCommandApplied(:final schedule) => {
        'type': 'applied',
        'schedule': _codec.encode(schedule),
      },
      ProjectScheduleCommandConflict(:final scheduleId, :final currentRevision) => {
        'type': 'conflict',
        'scheduleId': scheduleId.value,
        'revision': currentRevision.value,
      },
      ProjectScheduleCommandNotFound() => {'type': 'notFound'},
      ProjectScheduleCommandRejected(:final code) => {
        'type': 'rejected',
        'code': code,
      },
    },
  );

  ProjectScheduleCommandResult _decodeOutcome(String json) {
    final value = jsonDecode(json);
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Invalid stored command outcome');
    }
    return switch (value['type']) {
      'applied' => ProjectScheduleCommandApplied(
        _codec.decode(value['schedule'] as String),
      ),
      'conflict' => ProjectScheduleCommandConflict(
        scheduleId: ProjectScheduleId(value['scheduleId'] as String),
        currentRevision: ProjectScheduleRevision(value['revision'] as String),
      ),
      'notFound' => const ProjectScheduleCommandNotFound(),
      'rejected' => ProjectScheduleCommandRejected(value['code'] as String),
      _ => throw const FormatException('Unknown stored command outcome'),
    };
  }
}
