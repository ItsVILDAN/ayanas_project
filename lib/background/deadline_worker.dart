import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../core/database/app_database.dart';
import '../core/notifications/notification_service.dart';
import '../core/preferences/preferences.dart';
import '../features/tasks/data/task_mapper.dart';
import '../features/tasks/domain/deadline_check.dart';

const deadlineTaskUniqueName = 'studyflow.deadline-check';
const deadlineTaskName = 'deadlineCheck';

/// WorkManager entry point. Runs in a separate isolate without any widget
/// tree, so it initialises its own database, preferences and notifications.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    if (!(prefs.getBool(PrefKeys.notificationsEnabled) ?? false)) return true;

    final db = AppDatabase();
    try {
      final rows = await db.taskDao.incompleteWithDeadline();
      final report = checkDeadlines(
        rows.map(TaskMapper.fromRow),
        DateTime.now(),
      );
      if (!report.isEmpty) {
        await LocalNotificationService().showDeadlineReminder(report);
      }
      return true;
    } catch (e, st) {
      debugPrint('Deadline worker failed: $e\n$st');
      return false; // WorkManager will retry according to its back-off policy.
    } finally {
      await db.close();
    }
  });
}

/// Abstraction over WorkManager so widget tests do not hit platform channels.
abstract interface class BackgroundScheduler {
  Future<void> initialize();

  /// Registers the periodic check. With [replace] = false (app start) an
  /// already scheduled task is kept untouched, so its period is not reset.
  Future<void> enableDeadlineChecks({bool replace = true});
  Future<void> disableDeadlineChecks();
}

class WorkmanagerScheduler implements BackgroundScheduler {
  @override
  Future<void> initialize() => Workmanager().initialize(callbackDispatcher);

  /// Periodic work is deferred by Android; it is not exact-time delivery.
  /// The first run happens soon after registration, later ones about every
  /// 3 hours.
  @override
  Future<void> enableDeadlineChecks({bool replace = true}) =>
      Workmanager().registerPeriodicTask(
        deadlineTaskUniqueName,
        deadlineTaskName,
        frequency: const Duration(hours: 3),
        existingWorkPolicy: replace
            ? ExistingPeriodicWorkPolicy.update
            : ExistingPeriodicWorkPolicy.keep,
        // Local-only check: no network needed, but skip runs while the
        // battery is low so reminders never drain a nearly empty phone.
        constraints: Constraints(
          networkType: NetworkType.notRequired,
          requiresBatteryNotLow: true,
        ),
      );

  @override
  Future<void> disableDeadlineChecks() =>
      Workmanager().cancelByUniqueName(deadlineTaskUniqueName);
}

final backgroundSchedulerProvider = Provider<BackgroundScheduler>(
  (ref) => WorkmanagerScheduler(),
);
