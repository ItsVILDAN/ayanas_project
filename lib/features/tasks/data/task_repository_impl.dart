import 'package:dio/dio.dart';

import '../domain/task.dart';
import '../domain/task_repository.dart';
import 'task_api.dart';
import 'task_dao.dart';
import 'task_mapper.dart';

class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl(this._dao, this._api, {this.remoteLimit = 30});

  final TaskDao _dao;
  final TaskApi _api;
  final int remoteLimit;

  @override
  Stream<List<Task>> watchTasks() =>
      _dao.watchAll().map((rows) => rows.map(TaskMapper.fromRow).toList());

  @override
  Stream<Task?> watchTask(int id) => _dao
      .watchById(id)
      .map((row) => row == null ? null : TaskMapper.fromRow(row));

  @override
  Future<int> addTask(TaskDraft draft) =>
      _dao.insertTask(TaskMapper.fromDraft(draft));

  @override
  Future<void> updateTask(Task task) async {
    final ok = await _dao.updateTask(TaskMapper.toRow(task));
    if (!ok) throw StateError('Task ${task.id} does not exist');
  }

  @override
  Future<void> setCompleted(int id, bool completed) =>
      _dao.setCompleted(id, completed);

  @override
  Future<void> deleteTask(int id) => _dao.deleteById(id);

  @override
  Future<int> refreshFromRemote() async {
    try {
      final response = await _api.getTodos(remoteLimit);
      await _dao.upsertRemote(
        response.todos.map(TaskMapper.fromRemote).toList(growable: false),
      );
      return response.todos.length;
    } on DioException catch (e) {
      throw TaskSyncException(_describe(e));
    } on TypeError {
      throw const TaskSyncException('The server returned unexpected data.');
    } on FormatException {
      throw const TaskSyncException('The server returned malformed data.');
    }
  }

  static String _describe(DioException e) => switch (e.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout =>
      'The request timed out. Check your connection and try again.',
    DioExceptionType.connectionError => 'No internet connection.',
    DioExceptionType.badResponse =>
      'Server error (${e.response?.statusCode ?? 'unknown'}). Try again later.',
    DioExceptionType.cancel => 'The request was cancelled.',
    _ => 'Could not load sample tasks. Try again.',
  };
}
