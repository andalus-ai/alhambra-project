import 'package:ky_project_core/ky_project_core.dart';
import 'package:test/test.dart';

void main() {
  final projectId = ProjectId('project-cpm');
  final a = ProjectScheduleTaskId('a');
  final b = ProjectScheduleTaskId('b');
  final c = ProjectScheduleTaskId('c');
  final baseline = ProjectCalendarDate(year: 2027, month: 1, day: 1);
  const calculator = ProjectScheduleCalculator();

  ProjectScheduleTask task(ProjectScheduleTaskId id, {
    ProjectCalendarDate? start,
    ProjectCalendarDate? end,
  }) => ProjectScheduleTask(
    id: id,
    title: 'Task ${id.value}',
    startDate: start,
    endDate: end,
  );

  ProjectSchedule schedule(List<ProjectScheduleTask> tasks,
      [List<ProjectScheduleDependency> dependencies = const []]) =>
    ProjectSchedule(
      projectId: projectId,
      title: 'CPM plan',
      tasks: tasks,
      dependencies: dependencies,
    );

  ProjectScheduleDependency edge(ProjectScheduleTaskId from,
      ProjectScheduleTaskId to, {
        ProjectScheduleDependencyType type =
            ProjectScheduleDependencyType.finishToStart,
        int lag = 0,
      }) => ProjectScheduleDependency(
        predecessorId: from,
        successorId: to,
        type: type,
        lagDays: lag,
      );

  ProjectScheduleCalculationInput input(Map<ProjectScheduleTaskId, int> days) =>
      ProjectScheduleCalculationInput(
        projectStartDate: baseline,
        durationDays: days,
      );

  group('ProjectScheduleCalculator', () {
    test('calculates forward/backward passes and a critical path', () {
      final value = schedule(
        [task(a), task(b), task(c)],
        [edge(a, b), edge(b, c)],
      );
      final result = calculator.calculate(value, input({a: 3, b: 2, c: 4}));

      expect(result.durationDays, 9);
      expect(result.projectFinishDate.toString(), '2027-01-10');
      expect(result.taskById(a)!.earliestStart.toString(), '2027-01-01');
      expect(result.taskById(b)!.earliestStart.toString(), '2027-01-04');
      expect(result.taskById(c)!.earliestFinish.toString(), '2027-01-10');
      expect(result.tasks.values.every((item) => item.totalFloatDays == 0),
          isTrue);
      expect(result.criticalPathTaskIds, [a, b, c]);
    });

    test('calculates float on a shorter parallel branch', () {
      final d = ProjectScheduleTaskId('d');
      final value = schedule(
        [task(a), task(b), task(c), task(d)],
        [edge(a, b), edge(b, c), edge(a, d)],
      );
      final result = calculator.calculate(
        value,
        input({a: 2, b: 4, c: 3, d: 1}),
      );

      expect(result.durationDays, 9);
      expect(result.taskById(d)!.totalFloatDays, 6);
      expect(result.taskById(d)!.freeFloatDays, 6);
      expect(result.taskById(a)!.isCritical, isTrue);
    });

    test('applies positive lag and negative lead in calendar days', () {
      final value = schedule([task(a), task(b)], [edge(a, b, lag: 2)]);
      final delayed = calculator.calculate(value, input({a: 2, b: 1}));
      expect(delayed.taskById(b)!.earliestStart.toString(), '2027-01-05');

      final leadValue = schedule([task(a), task(b)], [edge(a, b, lag: -1)]);
      final lead = calculator.calculate(leadValue, input({a: 2, b: 1}));
      expect(lead.taskById(b)!.earliestStart.toString(), '2027-01-02');
    });

    test('supports start-start, finish-finish, and start-finish constraints', () {
      final cases = <ProjectScheduleDependencyType, int>{
        ProjectScheduleDependencyType.startToStart: 0,
        ProjectScheduleDependencyType.finishToFinish: 2,
        ProjectScheduleDependencyType.startToFinish: 0,
      };
      for (final entry in cases.entries) {
        final value = schedule(
          [task(a), task(b)],
          [edge(a, b, type: entry.key)],
        );
        final result = calculator.calculate(value, input({a: 2, b: 4}));
        expect(
          baseline.daysUntil(result.taskById(b)!.earliestStart),
          entry.value,
          reason: entry.key.name,
        );
      }
    });

    test('uses task dates as earliest-start floors and finish deadlines', () {
      final start = ProjectCalendarDate(year: 2027, month: 1, day: 3);
      final deadline = ProjectCalendarDate(year: 2027, month: 1, day: 6);
      final value = schedule([task(a, start: start, end: deadline)]);
      final result = calculator.calculate(value, input({a: 2}));
      expect(result.taskById(a)!.earliestStart, start);
      expect(result.taskById(a)!.totalFloatDays, 1);
    });

    test('rejects missing, unknown, and negative durations', () {
      final value = schedule([task(a), task(b)], [edge(a, b)]);
      expect(
        () => calculator.calculate(value, input({a: 1})),
        throwsArgumentError,
      );
      expect(
        () => calculator.calculate(value, input({a: 1, b: 2, c: 3})),
        throwsArgumentError,
      );
      expect(
        () => input({a: -1}),
        throwsArgumentError,
      );
    });

    test('supports zero-duration milestones and empty schedules', () {
      final milestone = schedule([task(a)]);
      final result = calculator.calculate(milestone, input({a: 0}));
      expect(result.durationDays, 0);
      expect(result.taskById(a)!.isCritical, isTrue);

      final empty = schedule([]);
      final emptyResult = calculator.calculate(empty, input({}));
      expect(emptyResult.tasks, isEmpty);
      expect(emptyResult.durationDays, 0);
    });

    test('retains negative float when a deadline is impossible', () {
      final deadline = ProjectCalendarDate(year: 2027, month: 1, day: 2);
      final value = schedule([task(a, end: deadline)]);
      final result = calculator.calculate(value, input({a: 4}));
      expect(result.taskById(a)!.totalFloatDays, -3);
    });
  });
}
