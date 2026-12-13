import 'package:drift/drift.dart';

import 'subjects_table.dart';

/// Assignments. `subject_id` uses ON DELETE SET NULL: deleting a subject keeps
/// its tasks but leaves them without a subject.
@DataClassName('TaskRow')
class Tasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get description => text().nullable()();
  IntColumn get subjectId => integer().nullable().references(
    Subjects,
    #id,
    onDelete: KeyAction.setNull,
  )();

  /// Nullable: imported sample tasks have no real deadline.
  DateTimeColumn get deadline => dateTime().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// `local` (created in the app) or `remote` (imported sample data).
  TextColumn get source => text().withDefault(const Constant('local'))();

  /// Identifier of an imported remote record, used as the upsert key.
  IntColumn get remoteId => integer().nullable().unique()();

  /// DummyJSON `userId` of an imported record (schema v2). Used for the
  /// owner avatar; null for local tasks and rows imported before v2.
  IntColumn get remoteUserId => integer().nullable()();
}
