import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/clock.dart';
import '../../../core/widgets/state_views.dart';
import '../../subjects/presentation/subject_providers.dart';
import '../../tasks/domain/task.dart';
import '../../tasks/presentation/task_providers.dart';
import '../../tasks/presentation/widgets/task_tile.dart';
import '../domain/dashboard_summary.dart';

final dashboardSummaryProvider = Provider<AsyncValue<DashboardSummary>>((ref) {
  final now = ref.watch(nowProvider);
  return ref
      .watch(tasksProvider)
      .whenData((t) => DashboardSummary.from(t, now));
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardSummaryProvider);
    final now = ref.watch(nowProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: switch (summary) {
          AsyncData(:final value) => _DashboardBody(summary: value, now: now),
          AsyncError(:final error) => ErrorView(
            message: 'Could not load your tasks.\n$error',
            onRetry: () => ref.invalidate(tasksProvider),
          ),
          _ => const LoadingView(),
        },
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.summary, required this.now});
  final DashboardSummary summary;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final subjects = ref.watch(subjectMapProvider);
    final actions = ref.read(taskActionsProvider.notifier);

    Widget tile(Task t) => TaskTile(
      task: t,
      subject: subjects[t.subjectId],
      now: now,
      onTap: () => context.push('/tasks/${t.id}'),
      onToggle: () => actions.toggle(t),
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Text(
            DateFormat('EEEE, d MMMM').format(now),
            style: text.titleMedium,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: LayoutBuilder(
            builder: (context, c) {
              final columns = c.maxWidth >= 600 ? 4 : 2;
              final width = (c.maxWidth - (columns - 1) * 8) / columns;
              final cards = [
                _StatCard(
                  label: 'Due today',
                  value: summary.dueToday.where((t) => !t.isCompleted).length,
                  icon: Icons.today,
                ),
                _StatCard(
                  label: 'Upcoming (7 days)',
                  value: summary.upcoming.length,
                  icon: Icons.upcoming,
                ),
                _StatCard(
                  label: 'Overdue',
                  value: summary.overdue.length,
                  icon: Icons.warning_amber,
                  alert: summary.overdue.isNotEmpty,
                ),
                _StatCard(
                  label: 'Completed',
                  value: summary.completed,
                  icon: Icons.task_alt,
                ),
              ];
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in cards) SizedBox(width: width, child: c),
                ],
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: _ProgressCard(summary: summary),
        ),
        _Section(
          title: "Today's tasks",
          emptyText: 'Nothing due today.',
          children: [for (final t in summary.dueToday) tile(t)],
        ),
        if (summary.overdue.isNotEmpty)
          _Section(
            title: 'Overdue',
            emptyText: '',
            children: [for (final t in summary.overdue) tile(t)],
          ),
        _Section(
          title: 'Upcoming deadlines',
          emptyText: 'No deadlines in the next 7 days.',
          children: [for (final t in summary.upcoming.take(10)) tile(t)],
        ),
        if (summary.total == 0)
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: () => context.push('/tasks/new'),
              icon: const Icon(Icons.add),
              label: const Text('Create your first task'),
            ),
          ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.alert = false,
  });
  final String label;
  final int value;
  final IconData icon;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final fg = alert ? scheme.onErrorContainer : scheme.onSurface;
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: alert ? scheme.errorContainer : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: fg),
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                '$value',
                key: ValueKey(value),
                style: text.headlineMedium?.copyWith(color: fg),
              ),
            ),
            Text(label, style: text.bodyMedium?.copyWith(color: fg)),
          ],
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.summary});
  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final pct = (summary.progress * 100).round();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Overall progress',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            TweenAnimationBuilder<double>(
              tween: Tween(end: summary.progress),
              duration: const Duration(milliseconds: 500),
              builder: (context, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
                semanticsLabel: 'Completion progress',
                semanticsValue: '$pct',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${summary.completed} of ${summary.total} tasks completed ($pct%)',
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.emptyText,
    required this.children,
  });
  final String title;
  final String emptyText;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ),
      if (children.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(emptyText),
        )
      else
        ...children,
    ],
  );
}
