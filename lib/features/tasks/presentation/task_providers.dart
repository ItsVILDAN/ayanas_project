import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/clock.dart';
import '../data/task_api.dart';
import '../data/task_repository_impl.dart';
import '../domain/task.dart';
import '../domain/task_filter.dart';
import '../domain/task_repository.dart';

// ---- Dependency injection -------------------------------------------------

final taskApiProvider = Provider<TaskApi>(
  (ref) => TaskApi(ref.watch(dioProvider)),
);

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => TaskRepositoryImpl(
    ref.watch(appDatabaseProvider).taskDao,
    ref.watch(taskApiProvider),
  ),
);

// ---- Observed data --------------------------------------------------------

/// All tasks, observed from the local database (works offline).
final tasksProvider = StreamProvider<List<Task>>(
  (ref) => ref.watch(taskRepositoryProvider).watchTasks(),
);

final taskByIdProvider = StreamProvider.family<Task?, int>(
  (ref, id) => ref.watch(taskRepositoryProvider).watchTask(id),
);

// ---- Search / filter state ------------------------------------------------

class TaskFilterController extends Notifier<TaskFilter> {
  @override
  TaskFilter build() => const TaskFilter();

  void setQuery(String query) => state = state.copyWith(query: query);
  void setStatus(TaskStatusFilter status) =>
      state = state.copyWith(status: status);
}

final taskFilterProvider = NotifierProvider<TaskFilterController, TaskFilter>(
  TaskFilterController.new,
);

final filteredTasksProvider = Provider<AsyncValue<List<Task>>>((ref) {
  final filter = ref.watch(taskFilterProvider);
  final now = ref.watch(nowProvider);
  return ref
      .watch(tasksProvider)
      .whenData((t) => applyTaskFilter(t, filter, now));
});

// ---- Commands -------------------------------------------------------------

/// Coordinates task mutations and remote refresh. Its state is the status of
/// the last remote refresh (null = never run), so the UI can show a banner
/// with retry while still displaying cached tasks.
class TaskActions extends Notifier<AsyncValue<int>?> {
  @override
  AsyncValue<int>? build() => null;

  TaskRepository get _repo => ref.read(taskRepositoryProvider);

  Future<int> add(TaskDraft draft) => _repo.addTask(draft);
  Future<void> save(Task task) => _repo.updateTask(task);
  Future<void> toggle(Task task) =>
      _repo.setCompleted(task.id, !task.isCompleted);
  Future<void> delete(int id) => _repo.deleteTask(id);

  Future<void> refresh() async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(_repo.refreshFromRemote);
    if (ref.mounted) state = result;
  }

  void dismissSyncStatus() => state = null;
}

final taskActionsProvider = NotifierProvider<TaskActions, AsyncValue<int>?>(
  TaskActions.new,
);

/// Number of tasks per status filter, for the counts on the filter buttons.
final taskCountsProvider = Provider<Map<TaskStatusFilter, int>>((ref) {
  final tasks = ref.watch(tasksProvider).value ?? const <Task>[];
  final now = ref.watch(nowProvider);
  return {
    for (final f in TaskStatusFilter.values)
      f: applyTaskFilter(tasks, TaskFilter(status: f), now).length,
  };
});
