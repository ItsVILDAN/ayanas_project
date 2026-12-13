import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow/core/database/app_database.dart';
import 'package:studyflow/features/subjects/data/subject_repository_impl.dart';
import 'package:studyflow/features/tasks/data/task_dto.dart';
import 'package:studyflow/features/tasks/data/task_mapper.dart';

/// Schema v1 exactly as shipped in version 1.0.0 (before `remote_user_id`).
const _v1Schema = [
  'CREATE TABLE "subjects" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
      '"name" TEXT NOT NULL, "color_value" INTEGER NOT NULL)',
  'CREATE TABLE "tasks" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
      '"title" TEXT NOT NULL, "description" TEXT NULL, '
      '"subject_id" INTEGER NULL REFERENCES subjects (id) ON DELETE SET NULL, '
      '"deadline" INTEGER NULL, "is_completed" INTEGER NOT NULL DEFAULT 0 '
      'CHECK ("is_completed" IN (0, 1)), "created_at" INTEGER NOT NULL '
      "DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), "
      '"source" TEXT NOT NULL DEFAULT \'local\', "remote_id" INTEGER NULL UNIQUE)',
  'CREATE TABLE "schedule_entries" ("id" INTEGER NOT NULL PRIMARY KEY '
      'AUTOINCREMENT, "subject_id" INTEGER NOT NULL REFERENCES subjects (id) '
      'ON DELETE CASCADE, "day_of_week" INTEGER NOT NULL, '
      '"start_minutes" INTEGER NOT NULL, "end_minutes" INTEGER NOT NULL, '
      '"room" TEXT NULL)',
];

/// Opens an in-memory database that looks like a v1 install with data.
AppDatabase _openV1WithData() => AppDatabase(
  NativeDatabase.memory(
    setup: (raw) {
      for (final sql in _v1Schema) {
        raw.execute(sql);
      }
      raw.execute(
        "INSERT INTO subjects (name, color_value) VALUES ('Mathematics', 1)",
      );
      raw.execute(
        "INSERT INTO tasks (title, subject_id, deadline, source) "
        "VALUES ('Old local task', 1, 1800000000, 'local')",
      );
      raw.execute(
        "INSERT INTO tasks (title, source, remote_id) "
        "VALUES ('Old sample task', 'remote', 7)",
      );
      raw.execute(
        'INSERT INTO schedule_entries '
        '(subject_id, day_of_week, start_minutes, end_minutes) '
        'VALUES (1, 1, 540, 630)',
      );
      raw.execute('PRAGMA user_version = 1');
    },
  ),
);

void main() {
  test('migration v1 -> v2 adds remote_user_id and keeps all data', () async {
    final db = _openV1WithData();
    addTearDown(db.close);

    final tasks = await db.taskDao.watchAll().first;
    expect(tasks.map((t) => t.title).toSet(), {
      'Old local task',
      'Old sample task',
    });
    expect(tasks.every((t) => t.remoteUserId == null), isTrue);
    expect(tasks.firstWhere((t) => t.source == 'local').subjectId, 1);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 2);

    // Subjects and the schedule survived too.
    final subjects = await SubjectRepositoryImpl(db.subjectDao)
        .watchSubjects()
        .first;
    expect(subjects.single.name, 'Mathematics');
    expect(await db.scheduleDao.watchAll().first, hasLength(1));
  });

  test('after migration a refresh fills remote_user_id on old rows', () async {
    final db = _openV1WithData();
    addTearDown(db.close);

    await db.taskDao.upsertRemote([
      TaskMapper.fromRemote(
        const RemoteTodoDto(
          id: 7,
          todo: 'Sample',
          completed: false,
          userId: 42,
        ),
      ),
    ]);

    final sample = (await db.taskDao.watchAll().first).firstWhere(
      (t) => t.remoteId == 7,
    );
    expect(sample.remoteUserId, 42);
  });
}
