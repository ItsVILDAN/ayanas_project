import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../data/schedule_repository_impl.dart';
import '../domain/schedule_entry.dart';

final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => ScheduleRepositoryImpl(ref.watch(appDatabaseProvider).scheduleDao),
);

final scheduleEntriesProvider = StreamProvider<List<ScheduleEntry>>(
  (ref) => ref.watch(scheduleRepositoryProvider).watchEntries(),
);

/// Commands for the schedule screen. The UI calls these instead of the
/// repository, so screens only render state and forward events.
class ScheduleActions extends Notifier<void> {
  @override
  void build() {}

  ScheduleRepository get _repo => ref.read(scheduleRepositoryProvider);

  /// Validates [draft] and stores it. Returns an error message, or null.
  Future<String?> add(ScheduleEntryDraft draft) async {
    final error = draft.validate();
    if (error != null) return error;
    await _repo.addEntry(draft);
    return null;
  }

  Future<void> delete(int id) => _repo.deleteEntry(id);
}

final scheduleActionsProvider = NotifierProvider<ScheduleActions, void>(
  ScheduleActions.new,
);
