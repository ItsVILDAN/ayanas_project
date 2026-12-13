import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/clock.dart';
import '../../../core/widgets/state_views.dart';
import '../../subjects/domain/subject.dart';
import '../../subjects/presentation/subject_providers.dart';
import '../domain/schedule_entry.dart';
import 'schedule_providers.dart';

class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(scheduleEntriesProvider);
    final subjects = ref.watch(subjectMapProvider);
    final today = ref.watch(nowProvider).weekday;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedule'),
        actions: [
          IconButton(
            tooltip: 'Manage subjects',
            icon: const Icon(Icons.category_outlined),
            onPressed: () => context.push('/schedule/subjects'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-class',
        onPressed: () => _addEntry(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Add class'),
      ),
      body: switch (entries) {
        AsyncData(:final value) when value.isEmpty => EmptyView(
          icon: Icons.calendar_view_week,
          title: 'No classes yet',
          message: 'Add your weekly classes to build a timetable.',
          actions: [
            FilledButton.icon(
              onPressed: () => _addEntry(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('Add class'),
            ),
          ],
        ),
        AsyncData(:final value) => ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            for (var day = 1; day <= 7; day++)
              if (value.any((e) => e.dayOfWeek == day))
                _DaySection(
                  day: day,
                  isToday: day == today,
                  entries: value.where((e) => e.dayOfWeek == day).toList(),
                  subjects: subjects,
                  onDelete: (e) =>
                      ref.read(scheduleRepositoryProvider).deleteEntry(e.id),
                ),
          ],
        ),
        AsyncError(:final error) => ErrorView(
          message: 'Could not load schedule.\n$error',
          onRetry: () => ref.invalidate(scheduleEntriesProvider),
        ),
        _ => const LoadingView(),
      },
    );
  }

  Future<void> _addEntry(BuildContext context, WidgetRef ref) async {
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
      builder: (_) => _EntryDialog(subjects: subjects),
    );
    if (draft != null) {
      await ref.read(scheduleRepositoryProvider).addEntry(draft);
    }
  }
}

class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.day,
    required this.isToday,
    required this.entries,
    required this.subjects,
    required this.onDelete,
  });

  final int day;
  final bool isToday;
  final List<ScheduleEntry> entries;
  final Map<int, Subject> subjects;
  final ValueChanged<ScheduleEntry> onDelete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Semantics(
            header: true,
            child: Text(
              isToday
                  ? '${weekdayNames[day - 1]} (today)'
                  : weekdayNames[day - 1],
              style: text.titleMedium?.copyWith(
                fontWeight: isToday ? FontWeight.bold : null,
              ),
            ),
          ),
        ),
        for (final e in entries)
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: ListTile(
              leading: Icon(
                Icons.circle,
                color: Color(subjects[e.subjectId]?.colorValue ?? 0xFF9E9E9E),
              ),
              title: Text(subjects[e.subjectId]?.name ?? 'Unknown subject'),
              subtitle: Text(
                [
                  '${formatMinutes(e.startMinutes)}–${formatMinutes(e.endMinutes)}',
                  if (e.room != null) 'Room ${e.room}',
                ].join(' · '),
              ),
              trailing: IconButton(
                tooltip: 'Delete class',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => onDelete(e),
              ),
            ),
          ),
      ],
    );
  }
}

class _EntryDialog extends StatefulWidget {
  const _EntryDialog({required this.subjects});
  final List<Subject> subjects;

  @override
  State<_EntryDialog> createState() => _EntryDialogState();
}

class _EntryDialogState extends State<_EntryDialog> {
  late int _subjectId = widget.subjects.first.id;
  int _day = DateTime.now().weekday;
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
