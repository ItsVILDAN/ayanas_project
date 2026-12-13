import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui.dart';
import '../../subjects/presentation/subject_providers.dart';
import '../domain/task.dart';
import '../domain/task_filter.dart';
import 'task_providers.dart';
import 'widgets/task_tile.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  late final TextEditingController _search = TextEditingController(
    text: ref.read(taskFilterProvider).query,
  );
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 300),
      () => ref.read(taskFilterProvider.notifier).setQuery(value),
    );
  }

  Future<void> _refresh() => ref.read(taskActionsProvider.notifier).refresh();

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(taskFilterProvider);
    final allTasks = ref.watch(tasksProvider);
    final visible = ref.watch(filteredTasksProvider);
    final sync = ref.watch(taskActionsProvider);
    final subjects = ref.watch(subjectMapProvider);
    final now = ref.watch(nowProvider);
    final s = Theme.of(context).colorScheme;
    final status = StatusColors.of(context);

    ref.listen(taskActionsProvider, (prev, next) {
      if (next is AsyncData<int> && prev is AsyncLoading) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported ${next.value} sample tasks')),
        );
      }
    });

    final tasks = allTasks.value ?? const <Task>[];
    final hasCachedTasks = tasks.isNotEmpty;
    int count(TaskStatusFilter f) =>
        applyTaskFilter(tasks, TaskFilter(status: f), now).length;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: kGutter,
        title: const Text('Tasks'),
        actions: [
          HeaderIconButton(
            tooltip: 'Import sample tasks from API',
            onPressed: sync is AsyncLoading ? null : _refresh,
            icon: Icons.cloud_download_outlined,
          ),
          const SizedBox(width: kGutter),
        ],
        bottom: sync is AsyncLoading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-task',
        onPressed: () => context.push('/tasks/new'),
        icon: const Icon(Icons.add),
        label: const Text('New task'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(kGutter, 4, kGutter, 12),
            child: SearchBar(
              controller: _search,
              hintText: 'Search tasks',
              elevation: const WidgetStatePropertyAll(0),
              backgroundColor: WidgetStatePropertyAll(s.surfaceContainerLowest),
              constraints: const BoxConstraints(minHeight: 52),
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              side: WidgetStateProperty.resolveWith(
                (states) => BorderSide(
                  color: states.contains(WidgetState.focused)
                      ? s.primary
                      : status.fieldBorder,
                  width: states.contains(WidgetState.focused) ? 2 : 1.5,
                ),
              ),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 14),
              ),
              leading: Icon(Icons.search, color: s.onSurfaceVariant),
              trailing: [
                if (_search.text.isNotEmpty)
                  IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _search.clear();
                      ref.read(taskFilterProvider.notifier).setQuery('');
                      setState(() {});
                    },
                  ),
              ],
              onChanged: (v) {
                setState(() {});
                _onQueryChanged(v);
              },
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: kGutter),
              children: [
                for (final f in TaskStatusFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _FilterButton(
                      label: _filterLabel(f),
                      count: count(f),
                      selected: filter.status == f,
                      onTap: () =>
                          ref.read(taskFilterProvider.notifier).setStatus(f),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (sync case AsyncError(:final error))
            MaterialBanner(
              backgroundColor: s.errorContainer,
              leading: Icon(Icons.cloud_off, color: s.onErrorContainer),
              content: Text(
                hasCachedTasks
                    ? '$error Your saved tasks are still available.'
                    : '$error',
                style: TextStyle(color: s.onErrorContainer),
              ),
              actions: [
                TextButton(
                  onPressed: () => ref
                      .read(taskActionsProvider.notifier)
                      .dismissSyncStatus(),
                  child: const Text('Dismiss'),
                ),
                TextButton(onPressed: _refresh, child: const Text('Retry')),
              ],
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: AppTheme.medium,
              child: switch (visible) {
                AsyncData(:final value) when value.isEmpty =>
                  !hasCachedTasks
                      ? EmptyView(
                          key: const ValueKey('empty'),
                          icon: Icons.assignment_outlined,
                          title: 'No tasks yet',
                          message: 'Create your first assignment or import sample tasks from the demo API.',
                          actions: [
                            FilledButton.icon(
                              onPressed: () => context.push('/tasks/new'),
                              icon: const Icon(Icons.add),
                              label: const Text('Create task'),
                            ),
                            OutlinedButton.icon(
                              onPressed: sync is AsyncLoading ? null : _refresh,
                              icon: const Icon(Icons.cloud_download_outlined),
                              label: const Text('Import samples'),
                            ),
                          ],
                        )
                      : const EmptyView(
                          key: ValueKey('no-match'),
                          icon: Icons.search_off,
                          title: 'Nothing matches',
                          message: 'Try another search or filter.',
                        ),
                AsyncData(:final value) => RefreshIndicator(
                  key: const ValueKey('list'),
                  onRefresh: _refresh,
                  child: ListView.builder(
                    padding: const EdgeInsets.only(top: 2, bottom: 96),
                    itemCount: value.length,
                    itemBuilder: (context, i) {
                      final task = value[i];
                      return TaskTile(
                        key: ValueKey(task.id),
                        task: task,
                        subject: subjects[task.subjectId],
                        now: now,
                        onTap: () => context.push('/tasks/${task.id}'),
                        onToggle: () => _toggle(task),
                      );
                    },
                  ),
                ),
                AsyncError(:final error) => ErrorView(
                  key: const ValueKey('error'),
                  message: 'Could not read saved tasks.\n$error',
                  onRetry: () => ref.invalidate(tasksProvider),
                ),
                _ => const LoadingView(key: ValueKey('loading')),
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggle(Task task) =>
      ref.read(taskActionsProvider.notifier).toggle(task);

  static String _filterLabel(TaskStatusFilter s) => switch (s) {
    TaskStatusFilter.all => 'All',
    TaskStatusFilter.active => 'Active',
    TaskStatusFilter.completed => 'Done',
    TaskStatusFilter.overdue => 'Overdue',
  };
}

/// Filter button with a count badge; selected state is filled indigo.
class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final fg = selected ? s.onPrimary : s.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label, $count',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: AppTheme.fast,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? s.primary : s.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected
                    ? s.primary
                    : StatusColors.of(context).fieldBorder,
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: text.labelMedium?.copyWith(color: fg, fontSize: 14),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? s.onPrimary.withValues(alpha: 0.2)
                        : s.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: text.labelSmall?.copyWith(
                      color: selected ? s.onPrimary : s.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
