import 'package:flutter/foundation.dart';

import '../../tasks/domain/task.dart';

@immutable
class DashboardSummary {
  const DashboardSummary({
    required this.total,
    required this.completed,
    required this.dueToday,
    required this.upcoming,
    required this.overdue,
  });

  final int total;
  final int completed;
  final List<Task> dueToday;

  /// Incomplete tasks due after today and within the next 7 days.
  final List<Task> upcoming;
  final List<Task> overdue;

  double get progress => total == 0 ? 0 : completed / total;

  factory DashboardSummary.from(List<Task> tasks, DateTime now) {
    final startOfToday = DateTime(now.year, now.month, now.day);
    final startOfTomorrow = startOfToday.add(const Duration(days: 1));
    final weekEnd = startOfToday.add(const Duration(days: 8));

    final dueToday = <Task>[], upcoming = <Task>[], overdue = <Task>[];
    for (final t in tasks) {
      final d = t.deadline;
      if (d == null) continue;
      final inToday = !d.isBefore(startOfToday) && d.isBefore(startOfTomorrow);
      if (inToday) {
        dueToday.add(t); // includes completed ones, shown ticked
      } else if (t.isCompleted) {
        continue;
      } else if (d.isBefore(startOfToday)) {
        overdue.add(t);
      } else if (d.isBefore(weekEnd)) {
        upcoming.add(t);
      }
    }
    int cmp(Task a, Task b) => a.deadline!.compareTo(b.deadline!);
    return DashboardSummary(
      total: tasks.length,
      completed: tasks.where((t) => t.isCompleted).length,
      dueToday: dueToday..sort(cmp),
      upcoming: upcoming..sort(cmp),
      overdue: overdue..sort(cmp),
    );
  }
}
