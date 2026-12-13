import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../background/deadline_worker.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/preferences/preferences.dart';

enum ReminderToggleResult { enabled, disabled, permissionDenied }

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
