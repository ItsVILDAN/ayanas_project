import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/notification_service.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/ui.dart';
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
    final s = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: kGutter,
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 32),
        children: [
          const SectionHeader(
            title: 'Appearance',
            padding: EdgeInsets.fromLTRB(0, 8, 0, 10),
          ),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text('System'),
                icon: Icon(Icons.brightness_auto_outlined),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text('Light'),
                icon: Icon(Icons.light_mode_outlined),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text('Dark'),
                icon: Icon(Icons.dark_mode_outlined),
              ),
            ],
            selected: {mode},
            onSelectionChanged: (sel) =>
                ref.read(themeModeProvider.notifier).setMode(sel.first),
          ),
          const SectionHeader(
            title: 'Notifications',
            padding: EdgeInsets.fromLTRB(0, 28, 0, 10),
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SwitchListTile(
                  key: const Key('reminders-switch'),
                  contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
                  secondary: _IconBox(Icons.notifications_active_outlined),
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
                const Divider(indent: 16, endIndent: 16),
                ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
                  leading: _IconBox(Icons.notifications_none),
                  title: const Text('Check deadlines now'),
                  subtitle: const Text(
                    'Shows a notification if tasks are due within 24h or overdue',
                  ),
                  trailing: Icon(
                    Icons.chevron_right,
                    color: s.onSurfaceVariant,
                  ),
                  onTap: () => _checkNow(context, ref),
                ),
              ],
            ),
          ),
          const SectionHeader(
            title: 'About',
            padding: EdgeInsets.fromLTRB(0, 28, 0, 10),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _IconBox(Icons.school_outlined),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('StudyFlow', style: text.titleSmall),
                        const SizedBox(height: 4),
                        Text(
                          'Your tasks, subjects and schedule are stored on this device and work offline. '
                          'Sample tasks come from the public DummyJSON demo API, which does not store your tasks.',
                          style: text.bodySmall?.copyWith(
                            color: s.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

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

class _IconBox extends StatelessWidget {
  const _IconBox(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: s.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 22, color: s.primary),
    );
  }
}
