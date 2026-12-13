import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui.dart';
import '../../subjects/presentation/subject_providers.dart';
import '../../tasks/domain/task.dart';
import '../../tasks/presentation/task_providers.dart';
import '../../tasks/presentation/widgets/task_tile.dart';
import '../domain/dashboard_summary.dart';
import 'dashboard_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardSummaryProvider);
    final now = ref.watch(nowProvider);
    final text = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 84,
        titleSpacing: kGutter,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat('EEEE, d MMMM').format(now),
              style: text.labelMedium?.copyWith(color: s.onSurfaceVariant),
            ),
            const SizedBox(height: 2),
            Text('Your day', style: text.headlineMedium),
          ],
        ),
        actions: [
          HeaderIconButton(
            icon: Icons.add,
            tooltip: 'New task',
            filled: true,
            onPressed: () => context.push('/tasks/new'),
          ),
          const SizedBox(width: kGutter),
        ],
      ),
      body: AnimatedSwitcher(
        duration: AppTheme.medium,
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
    final subjects = ref.watch(subjectMapProvider);
    final actions = ref.read(taskActionsProvider.notifier);
    final text = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;

    Widget tile(Task t) => TaskTile(
      key: ValueKey('dash-${t.id}'),
      task: t,
      subject: subjects[t.subjectId],
      now: now,
      onTap: () => context.push('/tasks/${t.id}'),
      onToggle: () => actions.toggle(t),
    );

    Widget empty(String message) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: kGutter, vertical: 4),
      child: Text(
        message,
        style: text.bodyMedium?.copyWith(color: s.onSurfaceVariant),
      ),
    );

    final dueTodayOpen = summary.dueToday.where((t) => !t.isCompleted).length;

    return ListView(
      padding: const EdgeInsets.only(top: 4, bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: kGutter),
          child: _HeroCard(summary: summary),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: kGutter),
          child: LayoutBuilder(
            builder: (context, c) {
              final columns = c.maxWidth >= 600 ? 4 : 2;
              const gap = 12.0;
              final cards = [
                _StatCard(
                  label: 'Due today',
                  value: dueTodayOpen,
                  icon: Icons.today_outlined,
                ),
                _StatCard(
                  label: 'Overdue',
                  value: summary.overdue.length,
                  icon: Icons.error_outline,
                  alert: summary.overdue.isNotEmpty,
                ),
                _StatCard(
                  label: 'Next 7 days',
                  value: summary.upcoming.length,
                  icon: Icons.date_range_outlined,
                ),
                _StatCard(
                  label: 'Completed',
                  value: summary.completed,
                  icon: Icons.task_alt,
                ),
              ];
              // Lazy grid inside the outer ListView: it sizes itself to its
              // content and lets the page do the scrolling.
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: cards.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: gap,
                  mainAxisSpacing: gap,
                  mainAxisExtent: 72,
                ),
                itemBuilder: (context, i) => cards[i],
              );
            },
          ),
        ),
        SectionHeader(
          title: 'Today',
          actionLabel: 'See all',
          onAction: () => context.go('/tasks'),
        ),
        if (summary.dueToday.isEmpty)
          empty('Nothing due today.')
        else
          for (final t in summary.dueToday) tile(t),
        if (summary.overdue.isNotEmpty) ...[
          const SectionHeader(title: 'Overdue'),
          for (final t in summary.overdue) tile(t),
        ],
        const SectionHeader(title: 'Upcoming'),
        if (summary.upcoming.isEmpty)
          empty('No deadlines in the next 7 days.')
        else
          for (final t in summary.upcoming.take(10)) tile(t),
        if (summary.total == 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(kGutter, 24, kGutter, 0),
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

/// Indigo progress card with a completion ring.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.summary});
  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final status = StatusColors.of(context);
    final text = Theme.of(context).textTheme;
    final pct = (summary.progress * 100).round();
    final onHero = status.onHero;

    final dueToday = summary.dueToday.where((t) => !t.isCompleted).toList();
    final focus = summary.overdue.isNotEmpty
        ? summary.overdue.first
        : dueToday.isNotEmpty
        ? dueToday.first
        : null;
    final hint = summary.total == 0
        ? 'Add a task to start tracking your progress.'
        : focus == null
        ? 'Nothing due today and nothing overdue. Nice work!'
        : '${dueToday.length} due today · ${summary.overdue.length} overdue.'
              ' Finish "${focus.title}" first.';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: status.hero,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Semantics(
            label: 'Completion progress',
            value: '$pct',
            excludeSemantics: true,
            child: SizedBox.square(
              dimension: 76,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: summary.progress),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: v,
                      strokeWidth: 8,
                      strokeCap: StrokeCap.round,
                      color: onHero,
                      backgroundColor: status.heroTrack,
                    ),
                    Center(
                      child: Text(
                        '${(v * 100).round()}%',
                        style: text.titleMedium?.copyWith(
                          color: onHero,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${summary.completed} of ${summary.total} tasks done',
                  style: text.titleMedium?.copyWith(color: onHero),
                ),
                const SizedBox(height: 4),
                Text(
                  hint,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(
                    color: onHero.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final fg = alert ? s.onErrorContainer : s.onSurface;
    final iconFg = alert ? s.onErrorContainer : s.primary;
    final iconBg = alert ? s.error.withValues(alpha: 0.15) : s.primaryContainer;
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: AppTheme.medium,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: alert ? s.errorContainer : s.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: alert ? s.error.withValues(alpha: 0.3) : s.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 22, color: iconFg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedSwitcher(
                    duration: AppTheme.medium,
                    child: Text(
                      '$value',
                      key: ValueKey(value),
                      style: text.titleLarge?.copyWith(color: fg, height: 1.1),
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelMedium?.copyWith(
                      color: alert ? fg : s.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
