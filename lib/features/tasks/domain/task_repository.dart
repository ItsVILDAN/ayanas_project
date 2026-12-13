import 'task.dart';

/// Contract used by the presentation layer. Implementations decide where the
/// data lives (Drift + REST in the app, in-memory fakes in tests).
abstract interface class TaskRepository {
  Stream<List<Task>> watchTasks();
  Stream<Task?> watchTask(int id);
  Future<int> addTask(TaskDraft draft);
  Future<void> updateTask(Task task);
  Future<void> setCompleted(int id, bool completed);
  Future<void> deleteTask(int id);

  /// Fetches sample tasks from the REST API and upserts them locally.
  /// Returns the number of records received. Throws [TaskSyncException] on
  /// failure; cached local tasks are never removed.
  Future<int> refreshFromRemote();
}

class TaskSyncException implements Exception {
  const TaskSyncException(this.message);
  final String message;
  @override
  String toString() => message;
}
