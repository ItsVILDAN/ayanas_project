import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/clock.dart';
import '../../../core/widgets/state_views.dart';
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

    ref.listen(taskActionsProvider, (prev, next) {
      if (next is AsyncData<int> && prev is AsyncLoading) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported ${next.value} sample tasks')),
        );
      }
    });

    final hasCachedTasks = allTasks.value?.isNotEmpty ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
        actions: [
          IconButton(
            tooltip: 'Import sample tasks from API',
            onPressed: sync is AsyncLoading ? null : _refresh,
            icon: const Icon(Icons.cloud_download_outlined),
          ),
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
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: SearchBar(
              controller: _search,
              hintText: 'Search tasks',
              leading: const Icon(Icons.search),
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
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final s in TaskStatusFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(_filterLabel(s)),
                      selected: filter.status == s,
                      onSelected: (_) =>
                          ref.read(taskFilterProvider.notifier).setStatus(s),
                    ),
                  ),
              ],
            ),
          ),
          if (sync case AsyncError(:final error))
            MaterialBanner(
              leading: const Icon(Icons.cloud_off),
              content: Text(
                hasCachedTasks
                    ? '$error Your saved tasks are still available.'
                    : '$error',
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
              duration: const Duration(milliseconds: 250),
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
                    padding: const EdgeInsets.only(top: 4, bottom: 96),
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
    TaskStatusFilter.completed => 'Completed',
    TaskStatusFilter.overdue => 'Overdue',
  };
}
