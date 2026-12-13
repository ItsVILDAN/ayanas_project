import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studyflow/app.dart';
import 'package:studyflow/background/deadline_worker.dart';
import 'package:studyflow/core/notifications/notification_service.dart';
import 'package:studyflow/core/preferences/preferences.dart';
import 'package:studyflow/core/utils/clock.dart';
import 'package:studyflow/features/schedule/domain/schedule_entry.dart';
import 'package:studyflow/features/schedule/presentation/schedule_providers.dart';
import 'package:studyflow/features/subjects/domain/subject.dart';
import 'package:studyflow/features/subjects/presentation/subject_providers.dart';
import 'package:studyflow/features/tasks/domain/deadline_check.dart';
import 'package:studyflow/features/tasks/domain/task.dart';
import 'package:studyflow/features/tasks/domain/task_repository.dart';
import 'package:studyflow/features/tasks/presentation/task_providers.dart';

/// Simple reactive in-memory store: emits the current value on listen.
class _Store<T> {
  _Store(this.value);
  T value;
  final _changes = StreamController<T>.broadcast();

  Stream<T> watch() async* {
    yield value;
    yield* _changes.stream;
  }

  void set(T v) {
    value = v;
    _changes.add(v);
  }
}

class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository([List<Task> initial = const []])
    : _store = _Store(List.of(initial)),
      _nextId = initial.fold(0, (m, t) => t.id > m ? t.id : m) + 1;

  final _Store<List<Task>> _store;
  int _nextId;

  List<Task> get tasks => _store.value;

  @override
  Stream<List<Task>> watchTasks() => _store.watch();

  @override
  Stream<Task?> watchTask(int id) =>
      watchTasks().map((l) => l.where((t) => t.id == id).firstOrNull);

  @override
  Future<int> addTask(TaskDraft d) async {
    final id = _nextId++;
    _store.set([
      ..._store.value,
      Task(
        id: id,
        title: d.title,
        description: d.description,
        subjectId: d.subjectId,
        deadline: d.deadline,
        createdAt: DateTime(2026, 1, 1),
      ),
    ]);
    return id;
  }

  @override
  Future<void> updateTask(Task task) async =>
      _store.set([for (final t in _store.value) t.id == task.id ? task : t]);

  @override
  Future<void> setCompleted(int id, bool completed) async => _store.set([
    for (final t in _store.value)
      t.id == id ? t.copyWith(isCompleted: completed) : t,
  ]);

  @override
  Future<void> deleteTask(int id) async =>
      _store.set(_store.value.where((t) => t.id != id).toList());

  @override
  Future<int> refreshFromRemote() async => 0;
}

class FakeSubjectRepository implements SubjectRepository {
  final _store = _Store<List<Subject>>(const [
    Subject(id: 1, name: 'Mathematics', colorValue: 0xFF4F46E5),
  ]);

  @override
  Stream<List<Subject>> watchSubjects() => _store.watch();

  @override
  Future<int> addSubject(String name, int colorValue) async {
    final id = _store.value.length + 1;
    _store.set([
      ..._store.value,
      Subject(id: id, name: name, colorValue: colorValue),
    ]);
    return id;
  }

  @override
  Future<void> deleteSubject(int id) async =>
      _store.set(_store.value.where((s) => s.id != id).toList());
}

class FakeScheduleRepository implements ScheduleRepository {
  final _store = _Store<List<ScheduleEntry>>(const [
    ScheduleEntry(
      id: 1,
      subjectId: 1,
      dayOfWeek: 1,
      startMinutes: 540,
      endMinutes: 630,
      room: '101',
    ),
  ]);

  @override
  Stream<List<ScheduleEntry>> watchEntries() => _store.watch();

  @override
  Future<int> addEntry(ScheduleEntryDraft d) async => 0;

  @override
  Future<void> deleteEntry(int id) async {}
}

class FakeNotificationService implements NotificationService {
  final shown = <DeadlineReport>[];
  bool grant = true;
  @override
  Future<void> init() async {}
  @override
  Future<bool> requestPermission() async => grant;
  @override
  Future<bool> areNotificationsEnabled() async => grant;
  @override
  Future<void> showDeadlineReminder(DeadlineReport report) async =>
      shown.add(report);
}

class FakeScheduler implements BackgroundScheduler {
  bool enabled = false;
  @override
  Future<void> initialize() async {}
  @override
  Future<void> enableDeadlineChecks({bool replace = true}) async =>
      enabled = true;
  @override
  Future<void> disableDeadlineChecks() async => enabled = false;
}

final fixedNow = DateTime(2026, 12, 14, 10);

Future<SharedPreferences> pumpStudyFlow(
  WidgetTester tester, {
  FakeTaskRepository? tasks,
}) async {
  // Phone-sized surface so the bottom NavigationBar is used.
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  // Reduce motion, as a user can in Android settings: looping animations
  // (the pulsing "Now" dot) stand still so pumpAndSettle can finish.
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        taskRepositoryProvider.overrideWithValue(tasks ?? FakeTaskRepository()),
        subjectRepositoryProvider.overrideWithValue(FakeSubjectRepository()),
        scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()),
        notificationServiceProvider.overrideWithValue(
          FakeNotificationService(),
        ),
        backgroundSchedulerProvider.overrideWithValue(FakeScheduler()),
        nowProvider.overrideWithValue(fixedNow),
      ],
      child: const StudyFlowApp(),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

Future<void> tapNav(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}
