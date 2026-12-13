import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow/core/widgets/ui.dart';
import 'package:studyflow/features/tasks/domain/task.dart';

import '../helpers/fakes.dart';

void main() {
  testWidgets('UI 1: navigates Dashboard -> Tasks -> Schedule -> Settings', (
    tester,
  ) async {
    await pumpStudyFlow(
      tester,
      tasks: FakeTaskRepository([
        Task(
          id: 1,
          title: 'Physics lab',
          deadline: DateTime(2026, 12, 14, 15),
          createdAt: DateTime(2026, 12, 1),
        ),
      ]),
    );

    expect(find.widgetWithText(AppBar, 'Your day'), findsOneWidget);
    expect(find.text('15:00'), findsOneWidget); // due time in the task card
    expect(find.widgetWithText(StatusPill, 'Today'), findsOneWidget);
    expect(find.text('Physics lab'), findsOneWidget);

    await tapNav(tester, 'Tasks');
    expect(find.widgetWithText(AppBar, 'Tasks'), findsOneWidget);
    expect(find.byType(SearchBar), findsOneWidget);

    await tapNav(tester, 'Schedule');
    expect(find.widgetWithText(AppBar, 'Schedule'), findsOneWidget);
    // fixedNow is a Monday: today is pre-selected in the week strip.
    expect(find.textContaining('Monday · 1 class'), findsOneWidget);
    expect(find.text('Mathematics'), findsOneWidget);
    // 10:00 is inside the 09:00-10:30 class, so it is marked as happening now.
    expect(find.widgetWithText(StatusPill, 'Now'), findsOneWidget);

    await tapNav(tester, 'Settings');
    expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);
  });

  testWidgets('UI 2: creates a task through the form', (tester) async {
    final repo = FakeTaskRepository();
    await pumpStudyFlow(tester, tasks: repo);
    await tapNav(tester, 'Tasks');
    expect(find.text('No tasks yet'), findsOneWidget);

    await tester.tap(find.text('New task'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'New task'), findsOneWidget);

    // Empty title fails validation.
    await tester.tap(find.byKey(const Key('task-save-button')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a title'), findsOneWidget);
    expect(repo.tasks, isEmpty);

    await tester.enterText(
      find.byKey(const Key('task-title-field')),
      'Write lab report',
    );
    await tester.tap(find.byKey(const Key('task-save-button')));
    await tester.pumpAndSettle();

    expect(repo.tasks.single.title, 'Write lab report');
    expect(find.widgetWithText(AppBar, 'Tasks'), findsOneWidget);
    expect(find.text('Write lab report'), findsOneWidget);
  });

  testWidgets('UI 3: switching theme to dark applies and persists', (
    tester,
  ) async {
    final prefs = await pumpStudyFlow(tester);
    await tapNav(tester, 'Settings');

    BuildContext ctx() =>
        tester.element(find.widgetWithText(AppBar, 'Settings'));
    expect(Theme.of(ctx()).brightness, Brightness.light);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(Theme.of(ctx()).brightness, Brightness.dark);
    expect(prefs.getString('theme_mode'), 'dark');

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(Theme.of(ctx()).brightness, Brightness.light);
  });

  testWidgets('task completion toggle updates the list', (tester) async {
    final repo = FakeTaskRepository([
      Task(
        id: 1,
        title: 'Read notes',
        deadline: DateTime(2026, 12, 20),
        createdAt: DateTime(2026, 12, 1),
      ),
    ]);
    await pumpStudyFlow(tester, tasks: repo);
    await tapNav(tester, 'Tasks');
    await tester.tap(find.byTooltip('Mark as done'));
    await tester.pumpAndSettle();
    expect(repo.tasks.single.isCompleted, isTrue);
    expect(find.widgetWithText(StatusPill, 'Done'), findsOneWidget);
  });
}
