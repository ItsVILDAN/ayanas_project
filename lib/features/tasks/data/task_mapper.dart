import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/task.dart';
import 'task_dto.dart';

/// Converts between DTOs, Drift rows and the domain [Task].
///
/// Mapping policy for remote todos: DummyJSON has no subjects or deadlines,
/// so imported tasks get `subjectId = null` and `deadline = null` and are
/// labelled as sample data in the UI. No deadline is invented.
abstract final class TaskMapper {
  static Task fromRow(TaskRow row) => Task(
    id: row.id,
    title: row.title,
    description: row.description,
    subjectId: row.subjectId,
    deadline: row.deadline,
    isCompleted: row.isCompleted,
    createdAt: row.createdAt,
    source: row.source == 'remote' ? TaskSource.remote : TaskSource.local,
    remoteId: row.remoteId,
    remoteUserId: row.remoteUserId,
  );

  static TaskRow toRow(Task task) => TaskRow(
    id: task.id,
    title: task.title,
    description: task.description,
    subjectId: task.subjectId,
    deadline: task.deadline,
    isCompleted: task.isCompleted,
    createdAt: task.createdAt,
    source: task.source.name,
    remoteId: task.remoteId,
    remoteUserId: task.remoteUserId,
  );

  static TasksCompanion fromDraft(TaskDraft draft) => TasksCompanion.insert(
    title: draft.title.trim(),
    description: Value(_blankToNull(draft.description)),
    subjectId: Value(draft.subjectId),
    deadline: Value(draft.deadline),
    source: const Value('local'),
  );

  static TasksCompanion fromRemote(RemoteTodoDto dto) => TasksCompanion.insert(
    title: dto.todo.trim().isEmpty ? 'Untitled sample task' : dto.todo.trim(),
    isCompleted: Value(dto.completed),
    source: const Value('remote'),
    remoteId: Value(dto.id),
    remoteUserId: Value(dto.userId),
  );

  static String? _blankToNull(String? s) =>
      (s == null || s.trim().isEmpty) ? null : s.trim();
}
