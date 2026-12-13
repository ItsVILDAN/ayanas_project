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
