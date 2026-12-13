import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/tasks_table.dart';

part 'task_dao.g.dart';

@DriftAccessor(tables: [Tasks])
class TaskDao extends DatabaseAccessor<AppDatabase> with _$TaskDaoMixin {
  TaskDao(super.db);

  Stream<List<TaskRow>> watchAll() =>
      (select(tasks)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();

  Stream<TaskRow?> watchById(int id) =>
      (select(tasks)..where((t) => t.id.equals(id))).watchSingleOrNull();

  Future<TaskRow?> findById(int id) =>
      (select(tasks)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<TaskRow>> incompleteWithDeadline() => (select(
    tasks,
  )..where((t) => t.isCompleted.equals(false) & t.deadline.isNotNull())).get();

  Future<int> insertTask(TasksCompanion entry) => into(tasks).insert(entry);

  Future<bool> updateTask(TaskRow row) => update(tasks).replace(row);

  Future<int> setCompleted(int id, bool completed) =>
      (update(tasks)..where((t) => t.id.equals(id))).write(
        TasksCompanion(isCompleted: Value(completed)),
      );

  Future<int> deleteById(int id) =>
      (delete(tasks)..where((t) => t.id.equals(id))).go();

  /// Inserts imported records or refreshes their title if already present.
  /// Local completion state and edits to other fields are preserved.
  Future<void> upsertRemote(List<TasksCompanion> entries) async {
    await batch((b) {
      for (final e in entries) {
        b.insert(
          tasks,
          e,
          onConflict: DoUpdate(
            (old) =>
                TasksCompanion(title: e.title, remoteUserId: e.remoteUserId),
            target: [tasks.remoteId],
          ),
        );
      }
    });
  }
}
