import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studyflow/background/deadline_worker.dart';
import 'package:studyflow/core/notifications/notification_service.dart';
import 'package:studyflow/core/preferences/preferences.dart';
import 'package:studyflow/features/settings/presentation/settings_controller.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeNotificationService notifications;
  late FakeScheduler scheduler;
  late SharedPreferences prefs;

  Future<ProviderContainer> make({bool enabled = false}) async {
    SharedPreferences.setMockInitialValues({
      PrefKeys.notificationsEnabled: enabled,
    });
    prefs = await SharedPreferences.getInstance();
    notifications = FakeNotificationService();
    scheduler = FakeScheduler()..enabled = enabled;
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        notificationServiceProvider.overrideWithValue(notifications),
        backgroundSchedulerProvider.overrideWithValue(scheduler),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('enabling with permission schedules the worker and persists', () async {
    final c = await make();
    final r = await c.read(remindersEnabledProvider.notifier).setEnabled(true);
    expect(r, ReminderToggleResult.enabled);
    expect(c.read(remindersEnabledProvider), isTrue);
    expect(scheduler.enabled, isTrue);
    expect(prefs.getBool(PrefKeys.notificationsEnabled), isTrue);
  });

  test('denied permission keeps reminders off and does not schedule', () async {
    final c = await make();
    notifications.grant = false;
    final r = await c.read(remindersEnabledProvider.notifier).setEnabled(true);
    expect(r, ReminderToggleResult.permissionDenied);
    expect(c.read(remindersEnabledProvider), isFalse);
    expect(scheduler.enabled, isFalse);
    expect(prefs.getBool(PrefKeys.notificationsEnabled), isFalse);
  });

  test('permission revoked in system settings turns reminders off', () async {
    final c = await make(enabled: true);
    expect(c.read(remindersEnabledProvider), isTrue);
    notifications.grant = false;
    await c.read(remindersEnabledProvider.notifier).syncWithPermission();
    expect(c.read(remindersEnabledProvider), isFalse);
    expect(scheduler.enabled, isFalse);
  });
}
