import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'background/deadline_worker.dart';
import 'core/notifications/notification_service.dart';
import 'core/preferences/preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );

  try {
    await container.read(notificationServiceProvider).init();
    final scheduler = container.read(backgroundSchedulerProvider);
    await scheduler.initialize();
    if (prefs.getBool(PrefKeys.notificationsEnabled) ?? false) {
      await scheduler.enableDeadlineChecks(replace: false);
    }
  } catch (e) {
    // Reminders are optional; the app must still start if a plugin fails.
    debugPrint('Background/notification setup failed: $e');
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const StudyFlowApp(),
    ),
  );
}
