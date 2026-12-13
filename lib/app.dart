import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'core/utils/clock.dart';
import 'features/settings/presentation/settings_controller.dart';

class StudyFlowApp extends ConsumerStatefulWidget {
  const StudyFlowApp({super.key});

  @override
  ConsumerState<StudyFlowApp> createState() => _StudyFlowAppState();
}

class _StudyFlowAppState extends ConsumerState<StudyFlowApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Durable data lives in Drift; on resume only time-dependent values
    // ("today", "overdue") need recomputing.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.invalidate(nowProvider);
        _syncReminders();
      },
    );
    _syncReminders();
  }

  void _syncReminders() =>
      ref.read(remindersEnabledProvider.notifier).syncWithPermission();

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'StudyFlow',
      debugShowCheckedModeBanner: false,
      restorationScopeId: 'app',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
