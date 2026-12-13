import 'package:flutter/material.dart';

import '../../../../core/utils/formatting.dart';
import '../../../subjects/domain/subject.dart';
import '../../domain/task.dart';

/// List row for a task. Status is conveyed by icon + text, not colour alone.
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.now,
    required this.onTap,
    required this.onToggle,
    this.subject,
  });

  final Task task;
  final Subject? subject;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final overdue = task.isOverdue(now);

    final subtitleParts = <String>[
      if (subject != null) subject!.name,
      if (task.deadline != null)
        'Due ${formatDeadline(task.deadline!, now)}'
      else if (task.source == TaskSource.remote)
        'Sample task · no deadline'
      else
        'No deadline',
    ];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: task.isCompleted
            ? scheme.surfaceContainerHighest
            : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border(
          left: BorderSide(
            width: 4,
            color: subject != null
                ? Color(subject!.colorValue)
                : scheme.outlineVariant,
          ),
        ),
      ),
      // Transparent Material so ink splashes paint above the decoration.
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          onTap: onTap,
          leading: Semantics(
            button: true,
            checked: task.isCompleted,
            label: task.isCompleted
                ? 'Mark ${task.title} as not completed'
                : 'Mark ${task.title} as completed',
            excludeSemantics: true,
            child: IconButton(
              tooltip: task.isCompleted ? 'Mark as not done' : 'Mark as done',
              onPressed: onToggle,
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (c, a) =>
                    ScaleTransition(scale: a, child: c),
                child: Icon(
                  task.isCompleted
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  key: ValueKey(task.isCompleted),
                  color: task.isCompleted
                      ? scheme.primary
                      : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          title: Hero(
            tag: 'task-title-${task.id}',
            child: Material(
              type: MaterialType.transparency,
              child: Text(
                task.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.bodyLarge?.copyWith(
                  decoration: task.isCompleted
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
            ),
          ),
          subtitle: Text(subtitleParts.join(' · ')),
          trailing: overdue
              ? StatusChip(
                  label: 'Overdue',
                  icon: Icons.warning_amber,
                  color: scheme.error,
                )
              : task.isCompleted
              ? StatusChip(
                  label: 'Done',
                  icon: Icons.done,
                  color: scheme.primary,
                )
              : null,
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
  });
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: color),
      const SizedBox(width: 4),
      Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
      ),
    ],
  );
}
