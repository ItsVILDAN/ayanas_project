import 'package:drift/drift.dart';

/// Subjects (courses) a student attends.
@DataClassName('SubjectRow')
class Subjects extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();

  /// ARGB colour value, independent of the current theme.
  IntColumn get colorValue => integer()();
}
