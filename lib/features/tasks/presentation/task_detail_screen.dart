import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/clock.dart';
import '../../../core/widgets/state_views.dart';
import '../../subjects/presentation/subject_providers.dart';
import '../domain/task.dart';
import 'task_providers.dart';
import 'widgets/owner_avatar.dart';
import '../../../core/widgets/ui.dart';

class TaskDetailScreen extends ConsumerWidget {
  const TaskDetailScreen({super.key, required this.taskId});
  final int taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final taskAsync = ref.watch(taskByIdProvider(taskId));
    final task = taskAsync.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task details'),
        actions: [
          if (task != null) ...[
            IconButton(
              tooltip: 'Edit task',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/tasks/$taskId/edit'),
            ),
            IconButton(
              tooltip: 'Delete task',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(context, ref, task),
            ),
          ],
        ],
      ),
      body: switch (taskAsync) {
        AsyncData(value: null) => EmptyView(
          icon: Icons.help_outline,
          title: 'Task not found',
          message: 'It may have been deleted.',
          actions: [
            FilledButton(
              onPressed: () => context.go('/tasks'),
              child: const Text('Back to tasks'),
            ),
          ],
        ),
        AsyncData(value: final Task t) => _DetailBody(task: t),
        AsyncError(:final error) => ErrorView(
          message: '$error',
          onRetry: () => ref.invalidate(taskByIdProvider(taskId)),
        ),
        _ => const LoadingView(),
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Task task,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('"${task.title}" will be removed permanently.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await ref.read(taskActionsProvider.notifier).delete(task.id);
    if (!context.mounted) return;
    context.pop();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Deleted "${task.title}"')));
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.task});
  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subject = ref.watch(subjectMapProvider)[task.subjectId];
    final now = ref.watch(nowProvider);
    final text = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(kGutter, 8, kGutter, 24),
      children: [
        Hero(
          tag: 'task-title-${task.id}',
          child: Material(
            type: MaterialType.transparency,
            child: Text(task.title, style: text.headlineSmall),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            if (task.isOverdue(now))
              const StatusPill(
                label: 'Overdue',
                icon: Icons.error_outline,
                tone: PillTone.overdue,
              )
            else if (task.isCompleted)
              const StatusPill(
                label: 'Completed',
                icon: Icons.check,
                tone: PillTone.done,
              )
            else
              const StatusPill(
                label: 'In progress',
                icon: Icons.timelapse,
                tone: PillTone.neutral,
              ),
            if (task.source == TaskSource.remote)
              const StatusPill(
                label: 'Imported sample',
                icon: Icons.cloud_outlined,
                tone: PillTone.neutral,
              ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.event),
                title: const Text('Deadline'),
                subtitle: Text(
                  task.deadline == null
                      ? 'No deadline (sample data has none)'
                      : DateFormat('EEEE, d MMMM y · HH:mm')
                            .format(task.deadline!),
                ),
              ),
              ListTile(
                leading: Icon(
                  Icons.circle,
                  color: subject != null ? Color(subject.colorValue) : null,
                ),
                title: const Text('Subject'),
                subtitle: Text(subject?.name ?? 'None'),
              ),
              ListTile(
                leading: const Icon(Icons.notes),
                title: const Text('Description'),
                subtitle: Text(task.description ?? 'No description'),
              ),
              if (task.ownerAvatarUrl != null)
                ListTile(
                  leading: OwnerAvatar(
                    url: task.ownerAvatarUrl!,
                    userId: task.remoteUserId!,
                    size: 40,
                  ),
                  title: const Text('Imported from DummyJSON'),
                  subtitle: Text('Sample user #${task.remoteUserId}'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.tonalIcon(
          onPressed: () => ref.read(taskActionsProvider.notifier).toggle(task),
          icon: Icon(task.isCompleted ? Icons.undo : Icons.check),
          label: Text(task.isCompleted ? 'Mark as not done' : 'Mark as done'),
        ),
      ],
    );
  }
}
