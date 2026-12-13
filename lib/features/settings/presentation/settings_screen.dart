import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/notification_service.dart';
import '../../../core/theme/theme_controller.dart';
import '../../tasks/domain/deadline_check.dart';
import '../../tasks/presentation/task_providers.dart';
import 'settings_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final reminders = ref.watch(remindersEnabledProvider);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _header(context, 'Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text('System'),
                  icon: Icon(Icons.brightness_auto),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text('Light'),
                  icon: Icon(Icons.light_mode),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text('Dark'),
                  icon: Icon(Icons.dark_mode),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (s) =>
                  ref.read(themeModeProvider.notifier).setMode(s.first),
            ),
          ),
          const Divider(),
          _header(context, 'Notifications'),
          SwitchListTile(
            key: const Key('reminders-switch'),
            secondary: const Icon(Icons.notifications_active_outlined),
            title: const Text('Deadline reminders'),
            subtitle: const Text(
              'Checks in the background every few hours. Android decides the exact time.',
            ),
            value: reminders,
            onChanged: (v) async {
              final result = await ref
                  .read(remindersEnabledProvider.notifier)
                  .setEnabled(v);
              if (result == ReminderToggleResult.permissionDenied &&
                  context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Notification permission denied. Enable it in Android settings to get reminders.',
                    ),
                  ),
                );
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.notifications_none),
            title: const Text('Check deadlines now'),
            subtitle: const Text(
              'Shows a notification if tasks are due within 24h or overdue',
            ),
            onTap: () => _checkNow(context, ref),
          ),
          const Divider(),
          _header(context, 'About'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('StudyFlow'),
            subtitle: Text(
              'Your tasks, subjects and schedule are stored on this device and work offline. '
              'Sample tasks come from the public DummyJSON demo API, which does not store your tasks.',
              style: text.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    ),
  );

  Future<void> _checkNow(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final tasks = await ref.read(tasksProvider.future);
    final report = checkDeadlines(tasks, DateTime.now());
    if (report.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No tasks due within 24 hours.')),
      );
      return;
    }
    final service = ref.read(notificationServiceProvider);
    if (!await service.requestPermission()) {
      messenger.showSnackBar(
        SnackBar(content: Text('${report.title} (notifications are off)')),
      );
      return;
    }
    await service.showDeadlineReminder(report);
  }
}
