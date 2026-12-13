import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/schedule_entry.dart';
import 'schedule_dao.dart';

class ScheduleRepositoryImpl implements ScheduleRepository {
  ScheduleRepositoryImpl(this._dao);
  final ScheduleDao _dao;

  @override
  Stream<List<ScheduleEntry>> watchEntries() => _dao.watchAll().map(
    (rows) => rows
        .map(
          (r) => ScheduleEntry(
            id: r.id,
            subjectId: r.subjectId,
            dayOfWeek: r.dayOfWeek,
            startMinutes: r.startMinutes,
            endMinutes: r.endMinutes,
            room: r.room,
          ),
        )
        .toList(),
  );

  @override
  Future<int> addEntry(ScheduleEntryDraft draft) {
    final error = draft.validate();
    if (error != null) throw ArgumentError(error);
    final room = draft.room?.trim();
    return _dao.insertEntry(
      ScheduleEntriesCompanion.insert(
        subjectId: draft.subjectId,
        dayOfWeek: draft.dayOfWeek,
        startMinutes: draft.startMinutes,
        endMinutes: draft.endMinutes,
        room: Value(room == null || room.isEmpty ? null : room),
      ),
    );
  }

  @override
  Future<void> deleteEntry(int id) => _dao.deleteById(id);
}
