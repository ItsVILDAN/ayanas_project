import 'package:flutter/foundation.dart';

import 'task.dart';

enum TaskStatusFilter { all, active, completed, overdue }

@immutable
class TaskFilter {
  const TaskFilter({this.query = '', this.status = TaskStatusFilter.all});

  final String query;
  final TaskStatusFilter status;

  TaskFilter copyWith({String? query, TaskStatusFilter? status}) =>
      TaskFilter(query: query ?? this.query, status: status ?? this.status);
}

/// Filters by search text and status, then sorts: incomplete first, nearest
/// deadline first, tasks without a deadline last.
List<Task> applyTaskFilter(List<Task> tasks, TaskFilter filter, DateTime now) {
  final q = filter.query.trim().toLowerCase();
  final result = tasks.where((t) {
    if (q.isNotEmpty &&
        !t.title.toLowerCase().contains(q) &&
        !(t.description?.toLowerCase().contains(q) ?? false)) {
      return false;
    }
    return switch (filter.status) {
      TaskStatusFilter.all => true,
      TaskStatusFilter.active => !t.isCompleted,
      TaskStatusFilter.completed => t.isCompleted,
      TaskStatusFilter.overdue => t.isOverdue(now),
    };
  }).toList();

  result.sort((a, b) {
    if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
    final da = a.deadline, db = b.deadline;
    if (da == null && db == null) return b.createdAt.compareTo(a.createdAt);
    if (da == null) return 1;
    if (db == null) return -1;
    return da.compareTo(db);
  });
  return result;
}
