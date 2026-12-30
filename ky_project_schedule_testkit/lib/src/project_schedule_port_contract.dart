import 'package:ky_project_core/ky_project_core.dart';
import 'package:ky_project_schedule/ky_project_schedule.dart';
import 'package:test/test.dart';

/// Adapter-specific fixtures required by the reusable port conformance suite.
///
/// Each fixture must use isolated state and the adapter's real persistence and
/// security boundary, not an in-memory substitute, for production evidence.
abstract interface class ProjectSchedulePortContractFixture {
  ProjectScheduleReadPort get primaryReadPort;
  ProjectScheduleReadPort get secondaryReadPort;
  ProjectScheduleCommandPort get commandPort;

  ProjectId get primaryProjectId;
  ProjectId get secondaryProjectId;
  ProjectScheduleId get existingScheduleId;

  ProjectScheduleCommand get idempotentCreateCommand;
  ProjectScheduleCommand get conflictingIdempotencyCommand;
  ProjectScheduleCommand get staleRevisionCommand;
  ProjectScheduleCommand get auditedMutationCommand;

  Future<int> committedAuditOutboxCount();
  Future<void> failNextCommandCommit();
  Future<void> initialize();
}

/// Registers adapter conformance tests against a real host fixture.
///
/// Tests scope isolation, idempotent replay, conflicting key reuse, stale
/// revision conflicts and transactional audit/outbox atomicity.
void defineProjectSchedulePortContractTests({
  required String adapterName,
  required Future<ProjectSchedulePortContractFixture> Function()
      createFixture,
}) {
  group('$adapterName Project Schedule port conformance', () {
    test('reads are isolated to the authenticated Project scope', () async {
      final fixture = await createFixture();
      await fixture.initialize();

      final primary = await fixture.primaryReadPort.getSchedule(
        projectId: fixture.primaryProjectId,
        scheduleId: fixture.existingScheduleId,
      );
      final crossScope = await fixture.secondaryReadPort.getSchedule(
        projectId: fixture.primaryProjectId,
        scheduleId: fixture.existingScheduleId,
      );

      expect(primary, isNotNull);
      expect(crossScope, isNull);
      final secondarySchedules = await fixture.secondaryReadPort.listSchedules(
        projectId: fixture.secondaryProjectId,
      );
      expect(
        secondarySchedules.any(
          (schedule) => schedule.id == fixture.existingScheduleId,
        ),
        isFalse,
      );
    });

    test('idempotent replay returns original result without duplicate audit',
        () async {
      final fixture = await createFixture();
      await fixture.initialize();

      final before = await fixture.committedAuditOutboxCount();
      final first = await fixture.commandPort.execute(
        fixture.idempotentCreateCommand,
      );
      final afterFirst = await fixture.committedAuditOutboxCount();
      final replay = await fixture.commandPort.execute(
        fixture.idempotentCreateCommand,
      );
      final afterReplay = await fixture.committedAuditOutboxCount();

      expect(first, isA<ProjectScheduleCommandApplied>());
      expect(replay, isA<ProjectScheduleCommandApplied>());
      final firstSchedule = (first as ProjectScheduleCommandApplied).schedule;
      final replaySchedule =
          (replay as ProjectScheduleCommandApplied).schedule;
      expect(replaySchedule.id, firstSchedule.id);
      expect(replaySchedule.revision, firstSchedule.revision);
      expect(afterFirst, before + 1);
      expect(afterReplay, afterFirst);

      final conflicting = await fixture.commandPort.execute(
        fixture.conflictingIdempotencyCommand,
      );
      expect(conflicting, isA<ProjectScheduleCommandRejected>());
      expect(await fixture.committedAuditOutboxCount(), afterReplay);
    });

    test('stale expected revision is rejected as a conflict', () async {
      final fixture = await createFixture();
      await fixture.initialize();

      final result = await fixture.commandPort.execute(
        fixture.staleRevisionCommand,
      );
      expect(result, isA<ProjectScheduleCommandConflict>());
    });

    test('failed commit rolls back state and audit/outbox together', () async {
      final fixture = await createFixture();
      await fixture.initialize();

      final before = await fixture.committedAuditOutboxCount();
      await fixture.failNextCommandCommit();
      await expectLater(
        fixture.commandPort.execute(fixture.auditedMutationCommand),
        throwsA(anything),
      );
      expect(await fixture.committedAuditOutboxCount(), before);

      final retry = await fixture.commandPort.execute(
        fixture.auditedMutationCommand,
      );
      expect(retry, isA<ProjectScheduleCommandApplied>());
      expect(await fixture.committedAuditOutboxCount(), before + 1);
    });
  });
}
