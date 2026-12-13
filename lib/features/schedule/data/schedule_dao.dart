import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/schedule_entries_table.dart';

part 'schedule_dao.g.dart';

@DriftAccessor(tables: [ScheduleEntries])
class ScheduleDao extends DatabaseAccessor<AppDatabase>
    with _$ScheduleDaoMixin {
  ScheduleDao(super.db);

  Stream<List<ScheduleEntryRow>> watchAll() =>
      (select(scheduleEntries)..orderBy([
            (e) => OrderingTerm.asc(e.dayOfWeek),
            (e) => OrderingTerm.asc(e.startMinutes),
          ]))
          .watch();

  Future<int> insertEntry(ScheduleEntriesCompanion entry) =>
      into(scheduleEntries).insert(entry);

  Future<int> deleteById(int id) =>
      (delete(scheduleEntries)..where((e) => e.id.equals(id))).go();
}
