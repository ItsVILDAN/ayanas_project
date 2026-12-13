import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow/features/dashboard/domain/dashboard_summary.dart';
import 'package:studyflow/features/schedule/domain/schedule_entry.dart';
import 'package:studyflow/features/tasks/data/task_dto.dart';
import 'package:studyflow/features/tasks/domain/deadline_check.dart';
import 'package:studyflow/features/tasks/domain/task.dart';
import 'package:studyflow/features/tasks/domain/task_filter.dart';

void main() {
  final now = DateTime(2026, 12, 14, 10);
  Task task(
    int id, {
    String title = 'T',
    DateTime? deadline,
    bool done = false,
  }) => Task(
    id: id,
    title: title,
    deadline: deadline,
    isCompleted: done,
    createdAt: DateTime(2026, 12, 1),
  );

  final overdue = task(
    1,
    title: 'Overdue essay',
    deadline: now.subtract(const Duration(days: 2)),
  );
  final today = task(
    2,
    title: 'Today quiz',
    deadline: DateTime(2026, 12, 14, 16),
  );
  final soon = task(
    3,
    title: 'Lab report',
    deadline: DateTime(2026, 12, 17, 9),
  );
  final done = task(
    4,
    title: 'Done reading',
    deadline: DateTime(2026, 12, 15),
    done: true,
  );
  final sample = task(5, title: 'Sample without deadline');
  final all = [overdue, today, soon, done, sample];

  group('applyTaskFilter', () {
    test('search is case-insensitive and status filter works', () {
      expect(applyTaskFilter(all, const TaskFilter(query: 'LAB'), now), [soon]);
      expect(
        applyTaskFilter(
          all,
          const TaskFilter(status: TaskStatusFilter.completed),
          now,
        ),
        [done],
      );
      expect(
        applyTaskFilter(
          all,
          const TaskFilter(status: TaskStatusFilter.overdue),
          now,
        ),
        [overdue],
      );
    });

    test('sorts incomplete by deadline, null deadlines and completed last', () {
      expect(applyTaskFilter(all, const TaskFilter(), now), [
        overdue,
        today,
        soon,
        sample,
        done,
      ]);
    });
  });

  test('DashboardSummary groups tasks by day', () {
    final s = DashboardSummary.from(all, now);
    expect(s.total, 5);
    expect(s.completed, 1);
    expect(s.dueToday, [today]);
    expect(s.overdue, [overdue]);
    expect(s.upcoming, [soon]); // completed task tomorrow is excluded
    expect(s.progress, closeTo(0.2, 1e-9));
  });

  test('checkDeadlines reports overdue and due within 24h only', () {
    final r = checkDeadlines(all, now);
    expect(r.overdue, [overdue]);
    expect(r.dueSoon, [today]);
    expect(r.title, contains('1 due within 24h'));
    expect(checkDeadlines([done, sample], now).isEmpty, isTrue);
  });

  test('RemoteTodoResponse parses DummyJSON shape', () {
    final r = RemoteTodoResponse.fromJson({
      'todos': [
        {
          'id': 1,
          'todo': 'Do something nice',
          'completed': false,
          'userId': 152,
        },
      ],
      'total': 254,
      'skip': 0,
      'limit': 30,
    });
    expect(r.todos.single.todo, 'Do something nice');
    expect(r.total, 254);
    expect(
      () => RemoteTodoResponse.fromJson({'todos': 'oops'}),
      throwsA(isA<TypeError>()),
    );
  });

  test('ScheduleEntryDraft validation', () {
    const ok = ScheduleEntryDraft(
      subjectId: 1,
      dayOfWeek: 1,
      startMinutes: 540,
      endMinutes: 600,
    );
    const bad = ScheduleEntryDraft(
      subjectId: 1,
      dayOfWeek: 1,
      startMinutes: 600,
      endMinutes: 540,
    );
    expect(ok.validate(), isNull);
    expect(bad.validate(), isNotNull);
    expect(formatMinutes(545), '09:05');
  });
}
