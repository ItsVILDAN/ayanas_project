import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../background/deadline_worker.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/preferences/preferences.dart';
import '../../tasks/domain/deadline_check.dart';
import '../../tasks/presentation/task_providers.dart';

enum ReminderToggleResult { enabled, disabled, permissionDenied }

/// Outcome of "Check deadlines now", rendered by the settings screen.
sealed class CheckNowResult {
  const CheckNowResult();
}

class NothingDue extends CheckNowResult {
  const NothingDue();
}

class ReminderShown extends CheckNowResult {
  const ReminderShown();
}

/// Tasks are due but notifications are blocked; [summary] is shown inline.
class NotificationsBlocked extends CheckNowResult {
  const NotificationsBlocked(this.summary);
  final String summary;
}

/// Whether deadline reminders are on. Persisted in SharedPreferences and
/// mirrored to the WorkManager periodic task.
class RemindersController extends Notifier<bool> {
  @override
  bool build() =>
      ref
          .read(sharedPreferencesProvider)
          .getBool(PrefKeys.notificationsEnabled) ??
      false;

  Future<ReminderToggleResult> setEnabled(bool enabled) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final scheduler = ref.read(backgroundSchedulerProvider);
    if (enabled) {
      final granted = await ref
          .read(notificationServiceProvider)
          .requestPermission();
      if (!granted) {
        state = false;
        await prefs.setBool(PrefKeys.notificationsEnabled, false);
        return ReminderToggleResult.permissionDenied;
      }
      await scheduler.enableDeadlineChecks();
    } else {
      await scheduler.disableDeadlineChecks();
    }
    state = enabled;
    await prefs.setBool(PrefKeys.notificationsEnabled, enabled);
    return enabled
        ? ReminderToggleResult.enabled
        : ReminderToggleResult.disabled;
  }

  /// Runs the same deadline check as the background worker, right now.
  Future<CheckNowResult> checkNow() async {
    final tasks = await ref.read(taskRepositoryProvider).watchTasks().first;
    final report = checkDeadlines(tasks, DateTime.now());
    if (report.isEmpty) return const NothingDue();
    final service = ref.read(notificationServiceProvider);
    if (!await service.requestPermission()) {
      return NotificationsBlocked(report.title);
    }
    await service.showDeadlineReminder(report);
    return const ReminderShown();
  }

  /// Turns reminders off if the user revoked the notification permission in
  /// Android settings while they were on. Called on start and on resume.
  Future<void> syncWithPermission() async {
    if (!state) return;
    final allowed = await ref
        .read(notificationServiceProvider)
        .areNotificationsEnabled();
    if (!allowed && ref.mounted) await setEnabled(false);
  }
}

final remindersEnabledProvider = NotifierProvider<RemindersController, bool>(
  RemindersController.new,
);
