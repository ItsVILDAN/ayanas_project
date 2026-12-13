import 'package:flutter/foundation.dart';

import 'task.dart';

/// Result of inspecting incomplete tasks for reminders.
@immutable
class DeadlineReport {
  const DeadlineReport({required this.overdue, required this.dueSoon});

  final List<Task> overdue;
  final List<Task> dueSoon;

  bool get isEmpty => overdue.isEmpty && dueSoon.isEmpty;

  String get title {
    final parts = <String>[
      if (dueSoon.isNotEmpty) '${dueSoon.length} due within 24h',
      if (overdue.isNotEmpty) '${overdue.length} overdue',
    ];
    return 'StudyFlow: ${parts.join(', ')}';
  }

  String get body =>
      [...overdue, ...dueSoon].take(5).map((t) => t.title).join(' · ');
}

/// Pure function used by both the background worker and the "check now"
/// action: incomplete tasks that are overdue or due within [window].
DeadlineReport checkDeadlines(
  Iterable<Task> tasks,
  DateTime now, {
  Duration window = const Duration(hours: 24),
}) {
  final overdue = <Task>[];
  final dueSoon = <Task>[];
  for (final t in tasks) {
    final d = t.deadline;
    if (t.isCompleted || d == null) continue;
    if (d.isBefore(now)) {
      overdue.add(t);
    } else if (!d.isAfter(now.add(window))) {
      dueSoon.add(t);
    }
  }
  int byDeadline(Task a, Task b) => a.deadline!.compareTo(b.deadline!);
  return DeadlineReport(
    overdue: overdue..sort(byDeadline),
    dueSoon: dueSoon..sort(byDeadline),
  );
}
