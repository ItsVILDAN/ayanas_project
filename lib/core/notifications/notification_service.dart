import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/tasks/domain/deadline_check.dart';

/// Abstraction over local notifications so tests can replace it.
abstract interface class NotificationService {
  Future<void> init();

  /// Requests POST_NOTIFICATIONS on Android 13+. Returns whether granted.
  Future<bool> requestPermission();

  /// Whether notifications are currently allowed, without prompting.
  Future<bool> areNotificationsEnabled();
  Future<void> showDeadlineReminder(DeadlineReport report);
}

class LocalNotificationService implements NotificationService {
  LocalNotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _channelId = 'deadlines';
  static const _channelName = 'Deadline reminders';
  static const _reminderId = 1001;

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  @override
  Future<void> init() async {
    if (_initialized) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_notify'),
      ),
    );
    _initialized = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> requestPermission() async {
    await init();
    final android = _android;
    if (android == null) return false;
    final granted = await android.requestNotificationsPermission();
    return granted ?? await android.areNotificationsEnabled() ?? false;
  }

  @override
  Future<bool> areNotificationsEnabled() async {
    await init();
    return await _android?.areNotificationsEnabled() ?? false;
  }

  @override
  Future<void> showDeadlineReminder(DeadlineReport report) async {
    if (report.isEmpty) return;
    await init();
    await _plugin.show(
      id: _reminderId,
      title: report.title,
      body: report.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription:
              'Reminders about upcoming and overdue assignments',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
    );
  }
}

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => LocalNotificationService(),
);
