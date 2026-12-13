import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../features/schedule/data/schedule_dao.dart';
import '../../features/subjects/data/subject_dao.dart';
import '../../features/tasks/data/task_dao.dart';
import 'tables/schedule_entries_table.dart';
import 'tables/subjects_table.dart';
import 'tables/tasks_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Subjects, Tasks, ScheduleEntries],
  daos: [TaskDao, SubjectDao, ScheduleDao],
)
class AppDatabase extends _$AppDatabase {
  /// Pass an executor (e.g. `NativeDatabase.memory()`) in tests.
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _seedSubjects();
    },
    // Each step upgrades one version; data in existing rows is kept.
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // v2: owner of imported sample tasks, for the avatar image.
        await m.addColumn(tasks, tasks.remoteUserId);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _seedSubjects() async {
    await batch((b) {
      b.insertAll(subjects, [
        SubjectsCompanion.insert(name: 'Mathematics', colorValue: 0xFF4F46E5),
        SubjectsCompanion.insert(name: 'Programming', colorValue: 0xFF0D9488),
        SubjectsCompanion.insert(name: 'English', colorValue: 0xFFEA580C),
      ]);
    });
  }

  static QueryExecutor _openConnection() => driftDatabase(
    name: 'studyflow',
    // The WorkManager callback runs in another isolate; share one
    // connection so both isolates see consistent data.
    native: const DriftNativeOptions(shareAcrossIsolates: true),
  );
}
