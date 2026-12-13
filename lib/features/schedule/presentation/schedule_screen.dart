import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/formatting.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui.dart';
import '../../subjects/domain/subject.dart';
import '../../subjects/presentation/subject_providers.dart';
import '../domain/schedule_entry.dart';
import 'schedule_providers.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen>
    with RestorationMixin {
  /// Selected weekday (1 = Monday); null until first build → today.
  final _day = RestorableIntN(null);

  @override
  String? get restorationId => 'schedule';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) =>
      registerForRestoration(_day, 'day');

  @override
  void dispose() {
    _day.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(scheduleEntriesProvider);
    final subjects = ref.watch(subjectMapProvider);
    final now = ref.watch(nowProvider);
    final day = _day.value ?? now.weekday;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: kGutter,
        title: const Text('Schedule'),
        actions: [
          HeaderIconButton(
            tooltip: 'Manage subjects',
            icon: Icons.category_outlined,
            onPressed: () => context.push('/schedule/subjects'),
          ),
          HeaderIconButton(
            tooltip: 'Add class',
            icon: Icons.add,
            filled: true,
            onPressed: () => _addEntry(day),
          ),
          const SizedBox(width: kGutter),
        ],
      ),
      body: switch (entries) {
        AsyncData(:final value) when value.isEmpty => EmptyView(
          icon: Icons.calendar_view_week,
          title: 'No classes yet',
          message: 'Add your weekly classes to build a timetable.',
          actions: [
            FilledButton.icon(
              onPressed: () => _addEntry(day),
              icon: const Icon(Icons.add),
              label: const Text('Add class'),
            ),
          ],
        ),
        AsyncData(:final value) => _WeekView(
          entries: value,
          subjects: subjects,
          now: now,
          day: day,
          onSelectDay: (d) => setState(() => _day.value = d),
          onAdd: () => _addEntry(day),
          onDelete: (e) =>
              ref.read(scheduleRepositoryProvider).deleteEntry(e.id),
        ),
        AsyncError(:final error) => ErrorView(
          message: 'Could not load schedule.\n$error',
          onRetry: () => ref.invalidate(scheduleEntriesProvider),
        ),
        _ => const LoadingView(),
      },
    );
  }

  Future<void> _addEntry(int day) async {
    final subjects = ref.read(subjectsProvider).value ?? const [];
    if (subjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Add a subject first.'),
          action: SnackBarAction(
            label: 'Subjects',
            onPressed: () => context.push('/schedule/subjects'),
          ),
        ),
      );
      return;
    }
    final draft = await showDialog<ScheduleEntryDraft>(
      context: context,
      builder: (_) => _EntryDialog(subjects: subjects, initialDay: day),
    );
    if (draft != null) {
      await ref.read(scheduleRepositoryProvider).addEntry(draft);
      if (mounted) setState(() => _day.value = draft.dayOfWeek);
    }
  }
}

class _WeekView extends StatelessWidget {
  const _WeekView({
    required this.entries,
    required this.subjects,
    required this.now,
    required this.day,
    required this.onSelectDay,
    required this.onAdd,
    required this.onDelete,
  });

  final List<ScheduleEntry> entries;
  final Map<int, Subject> subjects;
  final DateTime now;
  final int day;
  final ValueChanged<int> onSelectDay;
  final VoidCallback onAdd;
  final ValueChanged<ScheduleEntry> onDelete;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: now.weekday - 1));
    final dayEntries = entries.where((e) => e.dayOfWeek == day).toList();
    final total = dayEntries.fold<int>(
      0,
      (sum, e) => sum + e.endMinutes - e.startMinutes,
    );
    final isToday = day == now.weekday;
    final nowMinutes = now.hour * 60 + now.minute;

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: kGutter - 2),
          child: Row(
            children: [
              for (var d = 1; d <= 7; d++)
                Expanded(
                  child: _DayCell(
                    date: monday.add(Duration(days: d - 1)),
                    selected: d == day,
                    isToday: d == now.weekday,
                    hasClasses: entries.any((e) => e.dayOfWeek == d),
                    onTap: () => onSelectDay(d),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(kGutter, 24, kGutter, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text.rich(
                    TextSpan(
                      text: weekdayNames[day - 1],
                      style: text.titleMedium,
                      children: [
                        TextSpan(
                          text:
                              ' · ${dayEntries.length} ${dayEntries.length == 1 ? 'class' : 'classes'}',
                          style: text.titleMedium?.copyWith(
                            color: s.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (total > 0)
                Text(
                  formatSpan(Duration(minutes: total)),
                  style: text.labelMedium?.copyWith(color: s.onSurfaceVariant),
                ),
            ],
          ),
        ),
        AnimatedSwitcher(
          duration: AppTheme.medium,
          child: dayEntries.isEmpty
              ? Padding(
                  key: ValueKey('empty-$day'),
                  padding: const EdgeInsets.symmetric(horizontal: kGutter),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: s.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: s.outlineVariant),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.free_breakfast_outlined,
                          color: s.onSurfaceVariant,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No classes on ${weekdayNames[day - 1]}.',
                          style: text.bodyMedium?.copyWith(
                            color: s.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: onAdd,
                          icon: const Icon(Icons.add),
                          label: const Text('Add class'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  key: ValueKey('day-$day'),
                  children: [
                    for (final e in dayEntries)
                      _ClassRow(
                        entry: e,
                        subject: subjects[e.subjectId],
                        isNow:
                            isToday &&
                            nowMinutes >= e.startMinutes &&
                            nowMinutes < e.endMinutes,
                        minutesLeft: e.endMinutes - nowMinutes,
                        onDelete: () => onDelete(e),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.selected,
    required this.isToday,
    required this.hasClasses,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final bool isToday;
  final bool hasClasses;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final fg = selected ? s.onPrimary : s.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${DateFormat('EEEE d MMMM').format(date)}${isToday ? ', today' : ''}${hasClasses ? '' : ', no classes'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: AppTheme.fast,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: selected ? s.primary : s.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected
                      ? s.primary
                      : isToday
                      ? s.primary.withValues(alpha: 0.6)
                      : s.outlineVariant,
                  width: isToday && !selected ? 1.5 : 1,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    DateFormat('E').format(date),
                    style: text.labelSmall?.copyWith(
                      color: selected ? fg : s.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${date.day}',
                    style: text.titleMedium?.copyWith(color: fg),
                  ),
                  const SizedBox(height: 4),
                  SubjectDot(
                    size: 5,
                    color: hasClasses
                        ? (selected ? s.onPrimary : s.primary)
                        : Colors.transparent,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ClassRow extends StatelessWidget {
  const _ClassRow({
    required this.entry,
    required this.subject,
    required this.isNow,
    required this.minutesLeft,
    required this.onDelete,
  });

  final ScheduleEntry entry;
  final Subject? subject;
  final bool isNow;
  final int minutesLeft;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final color = subject != null ? Color(subject!.colorValue) : s.outline;
    final details = [
      if (entry.room != null && entry.room!.isNotEmpty) 'Room ${entry.room}',
      if (isNow) '${formatSpan(Duration(minutes: minutesLeft))} left',
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 10),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 52,
              child: Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatMinutes(entry.startMinutes),
                      style: text.labelMedium?.copyWith(fontSize: 14),
                    ),
                    Text(
                      formatMinutes(entry.endMinutes),
                      style: text.labelSmall?.copyWith(
                        color: s.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: isNow ? s.primaryContainer : s.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isNow ? s.primary : s.outlineVariant,
                    width: isNow ? 1.5 : 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Row(
                  children: [
                    Container(width: 5, color: color),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    subject?.name ?? 'Unknown subject',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.titleSmall?.copyWith(
                                      color: isNow
                                          ? s.onPrimaryContainer
                                          : null,
                                    ),
                                  ),
                                ),
                                if (isNow) ...[
                                  const SizedBox(width: 8),
                                  const StatusPill(
                                    label: 'Now',
                                    icon: Icons.play_arrow_rounded,
                                    tone: PillTone.primary,
                                  ),
                                ],
                              ],
                            ),
                            if (details.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                details.join(' · '),
                                style: text.bodySmall?.copyWith(
                                  color: isNow
                                      ? s.onPrimaryContainer
                                      : s.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete class',
                      icon: Icon(
                        Icons.delete_outline,
                        color: s.onSurfaceVariant,
                      ),
                      onPressed: onDelete,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryDialog extends StatefulWidget {
  const _EntryDialog({required this.subjects, required this.initialDay});
  final List<Subject> subjects;
  final int initialDay;

  @override
  State<_EntryDialog> createState() => _EntryDialogState();
}

class _EntryDialogState extends State<_EntryDialog> {
  late int _subjectId = widget.subjects.first.id;
  late int _day = widget.initialDay;
  TimeOfDay _start = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 10, minute: 30);
  final _room = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _room.dispose();
    super.dispose();
  }

  int _m(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _pick(bool start) async {
    final t = await showTimePicker(
      context: context,
      initialTime: start ? _start : _end,
    );
    if (t != null) setState(() => start ? _start = t : _end = t);
  }

  void _submit() {
    final draft = ScheduleEntryDraft(
      subjectId: _subjectId,
      dayOfWeek: _day,
      startMinutes: _m(_start),
      endMinutes: _m(_end),
      room: _room.text,
    );
    final error = draft.validate();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, draft);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add class'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<int>(
              initialValue: _subjectId,
              decoration: const InputDecoration(labelText: 'Subject'),
              items: [
                for (final s in widget.subjects)
                  DropdownMenuItem(value: s.id, child: Text(s.name)),
              ],
              onChanged: (v) => setState(() => _subjectId = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _day,
              decoration: const InputDecoration(labelText: 'Day'),
              items: [
                for (var d = 1; d <= 7; d++)
                  DropdownMenuItem(value: d, child: Text(weekdayNames[d - 1])),
              ],
              onChanged: (v) => setState(() => _day = v!),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pick(true),
                    child: Text('Start ${formatMinutes(_m(_start))}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pick(false),
                    child: Text('End ${formatMinutes(_m(_end))}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _room,
              decoration: const InputDecoration(labelText: 'Room (optional)'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Add')),
      ],
    );
  }
}
