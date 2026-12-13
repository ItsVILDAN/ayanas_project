import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/subjects_table.dart';

part 'subject_dao.g.dart';

@DriftAccessor(tables: [Subjects])
class SubjectDao extends DatabaseAccessor<AppDatabase> with _$SubjectDaoMixin {
  SubjectDao(super.db);

  Stream<List<SubjectRow>> watchAll() =>
      (select(subjects)..orderBy([(s) => OrderingTerm.asc(s.name)])).watch();

  Future<int> insertSubject(String name, int colorValue) =>
      into(subjects)
          .insert(SubjectsCompanion.insert(name: name, colorValue: colorValue));

  Future<int> deleteById(int id) =>
      (delete(subjects)..where((s) => s.id.equals(id))).go();
}
