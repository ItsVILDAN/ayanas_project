import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/schedule/presentation/schedule_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/shell/home_shell.dart';
import '../../features/subjects/presentation/subjects_screen.dart';
import '../../features/tasks/presentation/task_detail_screen.dart';
import '../../features/tasks/presentation/task_form_screen.dart';
import '../../features/tasks/presentation/tasks_screen.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

int? _id(GoRouterState s) => int.tryParse(s.pathParameters['id'] ?? '');

Widget _invalidId() => Scaffold(
  appBar: AppBar(),
  body: const Center(child: Text('Invalid task link')),
);

GoRouter createRouter() => GoRouter(
  navigatorKey: _rootKey,
  initialLocation: '/',
  restorationScopeId: 'router',
  routes: [
    StatefulShellRoute.indexedStack(
      restorationScopeId: 'shell',
      builder: (context, state, shell) => HomeShell(navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const DashboardScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/tasks',
              builder: (_, _) => const TasksScreen(),
              routes: [
                // Detail and form screens cover the navigation bar.
                GoRoute(
                  path: 'new',
                  parentNavigatorKey: _rootKey,
                  builder: (_, _) => const TaskFormScreen(),
                ),
                GoRoute(
                  path: ':id',
                  parentNavigatorKey: _rootKey,
                  builder: (_, s) {
                    final id = _id(s);
                    return id == null
                        ? _invalidId()
                        : TaskDetailScreen(taskId: id);
                  },
                  routes: [
                    GoRoute(
                      path: 'edit',
                      parentNavigatorKey: _rootKey,
                      builder: (_, s) {
                        final id = _id(s);
                        return id == null
                            ? _invalidId()
                            : TaskFormScreen(taskId: id);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/schedule',
              builder: (_, _) => const ScheduleScreen(),
              routes: [
                GoRoute(
                  path: 'subjects',
                  parentNavigatorKey: _rootKey,
                  builder: (_, _) => const SubjectsScreen(),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              builder: (_, _) => const SettingsScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);

final routerProvider = Provider<GoRouter>((ref) {
  final router = createRouter();
  ref.onDispose(router.dispose);
  return router;
});
