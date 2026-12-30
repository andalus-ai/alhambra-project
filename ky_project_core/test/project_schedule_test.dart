import 'package:ky_project_core/ky_project_core.dart';
import 'package:test/test.dart';

void main() {
  final projectId = ProjectId('project-1');
  final a = ProjectScheduleTaskId('a');
  final b = ProjectScheduleTaskId('b');
  final c = ProjectScheduleTaskId('c');

  ProjectScheduleTask task(
    ProjectScheduleTaskId id, {
    ProjectScheduleTaskId? parentId,
    ProjectScheduleTaskStatus status = ProjectScheduleTaskStatus.notStarted,
    double progress = 0,
  }) =>
      ProjectScheduleTask(
        id: id,
        title: 'Task ${id.value}',
        parentId: parentId,
        status: status,
        progressPercent: progress,
      );

  ProjectSchedule schedule({
    List<ProjectScheduleTask>? tasks,
    List<ProjectScheduleDependency> dependencies = const [],
    int revision = 0,
  }) =>
      ProjectSchedule(
        projectId: projectId,
        title: 'Delivery plan',
        tasks: tasks ?? [task(a), task(b), task(c)],
        dependencies: dependencies,
        revision: revision,
      );

  group('ProjectScheduleTask', () {
    test('normalizes title and enforces progress bounds and status invariants', () {
      expect(task(a).title, 'Task a');
      expect(
        () => ProjectScheduleTask(id: a, title: ' '),
        throwsArgumentError,
      );
      expect(
        () => ProjectScheduleTask(id: a, title: 'A', progressPercent: 101),
        throwsArgumentError,
      );
      expect(
        () => ProjectScheduleTask(
          id: a,
          title: 'A',
          status: ProjectScheduleTaskStatus.completed,
          progressPercent: 90,
        ),
        throwsArgumentError,
      );
      expect(
        () => ProjectScheduleTask(
          id: a,
          title: 'A',
          status: ProjectScheduleTaskStatus.notStarted,
          progressPercent: 10,
        ),
        throwsArgumentError,
      );
    });

    test('validates task date ordering', () {
      final start = ProjectCalendarDate(year: 2026, month: 2, day: 2);
      final end = ProjectCalendarDate(year: 2026, month: 2, day: 1);
      expect(
        () => ProjectScheduleTask(
          id: a,
          title: 'Invalid dates',
          startDate: start,
          endDate: end,
        ),
        throwsArgumentError,
      );
    });
  });

  group('ProjectSchedule', () {
    test('copies collections and exposes immutable task/dependency lists', () {
      final source = [task(a)];
      final value = schedule(tasks: source);
      source.add(task(b));
      expect(value.tasks, hasLength(1));
      expect(() => value.tasks.add(task(c)), throwsUnsupportedError);
    });

    test('rejects duplicate IDs, missing parents and self-parenting', () {
      expect(() => schedule(tasks: [task(a), task(a)]), throwsArgumentError);
      expect(
        () => schedule(tasks: [task(a, parentId: b)]),
        throwsArgumentError,
      );
      expect(
        () => schedule(tasks: [task(a, parentId: a)]),
        throwsArgumentError,
      );
    });

    test('rejects parent hierarchy cycles', () {
      expect(
        () => schedule(tasks: [
          task(a, parentId: b),
          task(b, parentId: a),
        ]),
        throwsArgumentError,
      );
    });

    test('rejects missing, self-referential, duplicate and cyclic dependencies', () {
      final missing = ProjectScheduleTaskId('missing');
      expect(
        () => schedule(dependencies: [
          ProjectScheduleDependency(predecessorId: a, successorId: missing),
        ]),
        throwsArgumentError,
      );
      expect(
        () => schedule(dependencies: [
          ProjectScheduleDependency(predecessorId: a, successorId: a),
        ]),
        throwsArgumentError,
      );
      expect(
        () => schedule(dependencies: [
          ProjectScheduleDependency(predecessorId: a, successorId: b),
          ProjectScheduleDependency(predecessorId: b, successorId: a),
        ]),
        throwsArgumentError,
      );
      expect(
        () => schedule(dependencies: [
          ProjectScheduleDependency(predecessorId: a, successorId: b),
          ProjectScheduleDependency(predecessorId: a, successorId: b),
        ]),
        throwsArgumentError,
      );
    });

    test('supports all dependency types and signed lag values', () {
      final value = schedule(dependencies: [
        ProjectScheduleDependency(
          predecessorId: a,
          successorId: b,
          type: ProjectScheduleDependencyType.startToStart,
          lagDays: -2,
        ),
        const ProjectScheduleDependency(
          predecessorId: b,
          successorId: c,
          type: ProjectScheduleDependencyType.finishToFinish,
        ),
      ]);
      expect(value.dependencies, hasLength(2));
      expect(value.dependencies.first.lagDays, -2);
    });

    test('returns a new revision for every successful mutation', () {
      final original = schedule();
      final added = original.addTask(task(ProjectScheduleTaskId('d')));
      final updated = added.replaceTask(
        task(b, status: ProjectScheduleTaskStatus.inProgress, progress: 25),
      );
      expect(original.revision, 0);
      expect(added.revision, 1);
      expect(updated.revision, 2);
      expect(original.tasks, hasLength(3));
      expect(updated.taskById(b)!.progressPercent, 25);
    });

    test('prevents deleting tasks still referenced by relationships', () {
      final value = schedule(
        dependencies: [
          const ProjectScheduleDependency(predecessorId: a, successorId: b),
        ],
      );
      expect(() => value.removeTask(a), throwsArgumentError);
      expect(() => value.removeTask(ProjectScheduleTaskId('unknown')), throwsArgumentError);
      expect(value.removeDependency(value.dependencies.single).removeTask(a).tasks, hasLength(2));
    });

    test('rejects negative revisions', () {
      expect(() => schedule(revision: -1), throwsArgumentError);
    });
  });
}
