import 'package:drift/drift.dart';

import 'subjects_table.dart';

/// Weekly timetable. `day_of_week` follows [DateTime.weekday]:
/// 1 = Monday … 7 = Sunday. Times are minutes from midnight.
/// `subject_id` uses ON DELETE CASCADE: deleting a subject removes its classes.
@DataClassName('ScheduleEntryRow')
class ScheduleEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get subjectId =>
      integer().references(Subjects, #id, onDelete: KeyAction.cascade)();
  IntColumn get dayOfWeek => integer()();
  IntColumn get startMinutes => integer()();
  IntColumn get endMinutes => integer()();
  TextColumn get room => text().nullable()();
}
