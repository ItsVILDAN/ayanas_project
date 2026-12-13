import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:studyflow/core/database/app_database.dart';
import 'package:studyflow/features/subjects/data/subject_repository_impl.dart';
import 'package:studyflow/features/tasks/data/task_api.dart';
import 'package:studyflow/features/tasks/data/task_dto.dart';
import 'package:studyflow/features/tasks/data/task_repository_impl.dart';
import 'package:studyflow/features/tasks/domain/task.dart';
import 'package:studyflow/features/tasks/domain/task_repository.dart';

class MockTaskApi extends Mock implements TaskApi {}

void main() {
  late AppDatabase db;
  late MockTaskApi api;
  late TaskRepositoryImpl repo;

  // Drift stores DateTime with second precision.
  final deadline = DateTime(2027, 3, 1, 18, 0);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    api = MockTaskApi();
    repo = TaskRepositoryImpl(db.taskDao, api);
  });
  tearDown(() => db.close());

  Future<int> addSample([String title = 'Essay']) => repo.addTask(
    TaskDraft(
      title: title,
      description: 'Draft',
      subjectId: 1,
      deadline: deadline,
    ),
  );

  test('1. addTask inserts and the task appears in the stream', () async {
    final id = await addSample();
    final tasks = await repo.watchTasks().first;
    expect(tasks, hasLength(1));
    expect(tasks.single.id, id);
    expect(tasks.single.title, 'Essay');
    expect(tasks.single.deadline, deadline);
    expect(tasks.single.source, TaskSource.local);
    expect(tasks.single.isCompleted, isFalse);
  });

  test('2. updateTask changes title and deadline', () async {
    final id = await addSample();
    final task = (await repo.watchTask(id).first)!;
    final newDeadline = DateTime(2027, 4, 2, 9, 30);
    await repo.updateTask(
      task.copyWith(title: 'Final essay', deadline: () => newDeadline),
    );
    final updated = (await repo.watchTask(id).first)!;
    expect(updated.title, 'Final essay');
    expect(updated.deadline, newDeadline);
  });

  test('3. deleteTask removes the task', () async {
    final keep = await addSample('Keep');
    final remove = await addSample('Remove');
    await repo.deleteTask(remove);
    final tasks = await repo.watchTasks().first;
    expect(tasks.map((t) => t.id), [keep]);
  });

  test('4. setCompleted toggles and persists completion', () async {
    final id = await addSample();
    await repo.setCompleted(id, true);
    expect((await repo.watchTask(id).first)!.isCompleted, isTrue);
    await repo.setCompleted(id, false);
    expect((await repo.watchTask(id).first)!.isCompleted, isFalse);
  });

  test(
    '5. refreshFromRemote maps DTOs and upserts without duplicates',
    () async {
      when(() => api.getTodos(any())).thenAnswer(
        (_) async => const RemoteTodoResponse(
          todos: [
            RemoteTodoDto(
              id: 1,
              todo: 'Read chapter 3',
              completed: false,
              userId: 5,
            ),
            RemoteTodoDto(
              id: 2,
              todo: 'Lab report',
              completed: true,
              userId: 5,
            ),
          ],
          total: 2,
          skip: 0,
          limit: 30,
        ),
      );

      expect(await repo.refreshFromRemote(), 2);
      var tasks = await repo.watchTasks().first;
      expect(tasks, hasLength(2));
      final read = tasks.firstWhere((t) => t.remoteId == 1);
      expect(read.title, 'Read chapter 3');
      expect(read.source, TaskSource.remote);
      expect(
        read.deadline,
        isNull,
        reason: 'no deadline is invented for sample data',
      );
      expect(tasks.firstWhere((t) => t.remoteId == 2).isCompleted, isTrue);

      // Local completion survives a second refresh; records are not duplicated.
      await repo.setCompleted(read.id, true);
      await repo.refreshFromRemote();
      tasks = await repo.watchTasks().first;
      expect(tasks, hasLength(2));
      expect(tasks.firstWhere((t) => t.remoteId == 1).isCompleted, isTrue);
    },
  );

  test(
    '6. failed refresh throws TaskSyncException and keeps cached tasks',
    () async {
      await addSample();
      when(() => api.getTodos(any())).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/todos'),
          type: DioExceptionType.connectionError,
        ),
      );
      await expectLater(
        repo.refreshFromRemote(),
        throwsA(isA<TaskSyncException>()),
      );
      expect(await repo.watchTasks().first, hasLength(1));
    },
  );

  test(
    '7. deleting a subject nulls task.subjectId and cascades schedule',
    () async {
      final subjects = SubjectRepositoryImpl(db.subjectDao);
      final subjectId = await subjects.addSubject('Physics', 0xFF000000);
      final taskId = await repo.addTask(
        TaskDraft(title: 'Lab', subjectId: subjectId, deadline: deadline),
      );
      await db.scheduleDao.insertEntry(
        ScheduleEntriesCompanion.insert(
          subjectId: subjectId,
          dayOfWeek: 2,
          startMinutes: 600,
          endMinutes: 690,
        ),
      );

      await subjects.deleteSubject(subjectId);

      expect((await repo.watchTask(taskId).first)!.subjectId, isNull);
      expect(await db.scheduleDao.watchAll().first, isEmpty);
    },
  );

  test('stream emits again after insert (reactive query)', () async {
    final emissions = <int>[];
    final sub = repo.watchTasks().listen((l) => emissions.add(l.length));
    await pumpEventQueue();
    await addSample();
    await pumpEventQueue();
    await sub.cancel();
    expect(emissions, [0, 1]);
  });

  test('seeded subjects exist on first open', () async {
    final rows = await db.select(db.subjects).get();
    expect(
      rows.map((r) => r.name),
      containsAll(['Mathematics', 'Programming', 'English']),
    );
  });
}
