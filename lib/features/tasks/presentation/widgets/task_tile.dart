import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatting.dart';
import '../../../../core/widgets/ui.dart';
import '../../../subjects/domain/subject.dart';
import '../../domain/task.dart';
import 'owner_avatar.dart';

/// Bordered task card: square checkbox, title, subject dot + due time and a
/// status pill. Status is conveyed by icon + text, not colour alone.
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
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final overdue = task.isOverdue(now);
    final d = task.deadline;
    final dueToday =
        !task.isCompleted &&
        !overdue &&
        d != null &&
        DateUtils.isSameDay(d, now);

    final when = d != null
        ? formatDueShort(d, now)
        : task.source == TaskSource.remote
        ? 'sample · no deadline'
        : 'no deadline';
    final subtitle = subject != null ? '${subject!.name} · $when' : _cap(when);

    final pill = overdue
        ? const StatusPill(
            label: 'Overdue',
            icon: Icons.error_outline,
            tone: PillTone.overdue,
          )
        : task.isCompleted
        ? const StatusPill(
            label: 'Done',
            icon: Icons.check,
            tone: PillTone.done,
          )
        : dueToday
        ? const StatusPill(
            label: 'Today',
            icon: Icons.schedule,
            tone: PillTone.today,
          )
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kGutter, vertical: 5),
      child: AnimatedContainer(
        duration: AppTheme.medium,
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: s.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: overdue ? s.error.withValues(alpha: 0.35) : s.outlineVariant,
          ),
        ),
        // Transparent Material so ink splashes paint above the decoration.
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 14, 8),
              child: Row(
                children: [
                  _CheckBox(
                    checked: task.isCompleted,
                    title: task.title,
                    onToggle: onToggle,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Hero(
                          tag: 'task-title-${task.id}',
                          child: Material(
                            type: MaterialType.transparency,
                            child: AnimatedDefaultTextStyle(
                              duration: AppTheme.medium,
                              style: text.titleSmall!.copyWith(
                                color: task.isCompleted
                                    ? s.onSurfaceVariant
                                    : s.onSurface,
                                decoration: task.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                              child: Text(
                                task.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            if (subject != null) ...[
                              SubjectDot(color: Color(subject!.colorValue)),
                              const SizedBox(width: 6),
                            ] else if (task.ownerAvatarUrl != null) ...[
                              OwnerAvatar(
                                url: task.ownerAvatarUrl!,
                                userId: task.remoteUserId!,
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                            ],
                            Expanded(
                              child: Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall?.copyWith(
                                  color: s.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (pill != null) ...[const SizedBox(width: 8), pill],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _cap(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// 24 dp square checkbox (radius 8) inside a 44 dp hit area.
class _CheckBox extends StatelessWidget {
  const _CheckBox({
    required this.checked,
    required this.title,
    required this.onToggle,
  });

  final bool checked;
  final String title;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final status = StatusColors.of(context);
    return Semantics(
      button: true,
      checked: checked,
      label: checked
          ? 'Mark $title as not completed'
          : 'Mark $title as completed',
      excludeSemantics: true,
      child: Tooltip(
        message: checked ? 'Mark as not done' : 'Mark as done',
        child: InkResponse(
          onTap: onToggle,
          radius: 24,
          child: SizedBox.square(
            dimension: 44,
            child: Center(
              child: AnimatedContainer(
                duration: AppTheme.fast,
                curve: Curves.easeOut,
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: checked ? status.success : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: checked ? status.success : s.outline,
                    width: 2,
                  ),
                ),
                child: AnimatedSwitcher(
                  duration: AppTheme.fast,
                  transitionBuilder: (c, a) =>
                      ScaleTransition(scale: a, child: c),
                  child: checked
                      ? Icon(
                          Icons.check,
                          key: const ValueKey(true),
                          size: 16,
                          color: status.onSuccess,
                        )
                      : const SizedBox.shrink(key: ValueKey(false)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
