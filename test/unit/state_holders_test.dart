import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studyflow/background/deadline_worker.dart';
import 'package:studyflow/core/notifications/notification_service.dart';
import 'package:studyflow/core/preferences/preferences.dart';
import 'package:studyflow/features/schedule/domain/schedule_entry.dart';
import 'package:studyflow/features/schedule/presentation/schedule_providers.dart';
import 'package:studyflow/features/settings/presentation/settings_controller.dart';
import 'package:studyflow/features/tasks/domain/task.dart';
import 'package:studyflow/features/tasks/presentation/task_providers.dart';

import '../helpers/fakes.dart';

/// Records what the schedule state holder passes to the repository.
class _RecordingScheduleRepository implements ScheduleRepository {
  final added = <ScheduleEntryDraft>[];
  final deleted = <int>[];
  @override
  Stream<List<ScheduleEntry>> watchEntries() => const Stream.empty();
  @override
  Future<int> addEntry(ScheduleEntryDraft draft) async {
    added.add(draft);
    return added.length;
  }

  @override
  Future<void> deleteEntry(int id) async => deleted.add(id);
}

void main() {
  group('ScheduleActions', () {
    late _RecordingScheduleRepository repo;
    late ProviderContainer c;

    setUp(() {
      repo = _RecordingScheduleRepository();
      c = ProviderContainer(
        overrides: [scheduleRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
    });

    test('rejects a class that ends before it starts', () async {
      final error = await c
          .read(scheduleActionsProvider.notifier)
          .add(
            const ScheduleEntryDraft(
              subjectId: 1,
              dayOfWeek: 2,
              startMinutes: 600,
              endMinutes: 540,
            ),
          );
      expect(error, 'End time must be after start time.');
      expect(repo.added, isEmpty);
    });

    test('stores a valid class and deletes by id', () async {
      final actions = c.read(scheduleActionsProvider.notifier);
      final error = await actions.add(
        const ScheduleEntryDraft(
          subjectId: 1,
          dayOfWeek: 2,
          startMinutes: 540,
          endMinutes: 630,
        ),
      );
      await actions.delete(5);
      expect(error, isNull);
      expect(repo.added.single.dayOfWeek, 2);
      expect(repo.deleted, [5]);
    });
  });

  group('RemindersController.checkNow', () {
    late FakeNotificationService notifications;

    Future<ProviderContainer> make(List<Task> tasks) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      notifications = FakeNotificationService();
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          notificationServiceProvider.overrideWithValue(notifications),
          backgroundSchedulerProvider.overrideWithValue(FakeScheduler()),
          taskRepositoryProvider.overrideWithValue(FakeTaskRepository(tasks)),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    Task dueSoon() => Task(
      id: 1,
      title: 'Lab report',
      deadline: DateTime.now().add(const Duration(hours: 3)),
      createdAt: DateTime(2026, 12, 1),
    );

    test('nothing due: no notification', () async {
      final c = await make([]);
      final result = await c.read(remindersEnabledProvider.notifier).checkNow();
      expect(result, isA<NothingDue>());
      expect(notifications.shown, isEmpty);
    });

    test('task due soon with permission: reminder shown', () async {
      final c = await make([dueSoon()]);
      final result = await c.read(remindersEnabledProvider.notifier).checkNow();
      expect(result, isA<ReminderShown>());
      expect(notifications.shown.single.dueSoon.single.title, 'Lab report');
    });

    test('task due soon without permission: summary returned', () async {
      final c = await make([dueSoon()]);
      notifications.grant = false;
      final result = await c.read(remindersEnabledProvider.notifier).checkNow();
      expect(result, isA<NotificationsBlocked>());
      expect((result as NotificationsBlocked).summary, contains('1 due'));
      expect(notifications.shown, isEmpty);
    });
  });
}
