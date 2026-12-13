import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/state_views.dart';
import '../../subjects/presentation/subject_providers.dart';
import '../domain/task.dart';
import 'task_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatting.dart';
import '../../../core/widgets/ui.dart';

/// Create (`taskId == null`) or edit an assignment.
class TaskFormScreen extends ConsumerWidget {
  const TaskFormScreen({super.key, this.taskId});
  final int? taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = taskId;
    if (id == null) return const _TaskForm(initial: null);

    return switch (ref.watch(taskByIdProvider(id))) {
      AsyncData(value: final Task t) => _TaskForm(initial: t),
      AsyncData() => Scaffold(
        appBar: AppBar(title: const Text('Edit task')),
        body: const EmptyView(
          icon: Icons.help_outline,
          title: 'Task not found',
          message: 'It may have been deleted.',
        ),
      ),
      AsyncError(:final error) => Scaffold(
        appBar: AppBar(title: const Text('Edit task')),
        body: ErrorView(
          message: '$error',
          onRetry: () => ref.invalidate(taskByIdProvider(id)),
        ),
      ),
      _ => Scaffold(
        appBar: AppBar(title: const Text('Edit task')),
        body: const LoadingView(),
      ),
    };
  }
}

class _TaskForm extends ConsumerStatefulWidget {
  const _TaskForm({required this.initial});
  final Task? initial;

  @override
  ConsumerState<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends ConsumerState<_TaskForm> with RestorationMixin {
  final _formKey = GlobalKey<FormState>();

  // Restorable fields survive process death / activity recreation.
  late final _title = RestorableTextEditingController(
    text: widget.initial?.title,
  );
  late final _description = RestorableTextEditingController(
    text: widget.initial?.description,
  );
  late final _deadline = RestorableDateTimeN(
    widget.initial?.deadline ?? _defaultDeadline(),
  );
  late final _subjectId = RestorableIntN(widget.initial?.subjectId);
  bool _saving = false;

  bool get _isEdit => widget.initial != null;

  @override
  String? get restorationId => 'task_form_${widget.initial?.id ?? 'new'}';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_title, 'title');
    registerForRestoration(_description, 'description');
    registerForRestoration(_deadline, 'deadline');
    registerForRestoration(_subjectId, 'subject');
  }

  static DateTime _defaultDeadline() {
    final t = DateTime.now().add(const Duration(days: 1));
    return DateTime(t.year, t.month, t.day, 18);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _deadline.dispose();
    _subjectId.dispose();
    super.dispose();
  }

  DateTime get _current => _deadline.value ?? _defaultDeadline();

  void _setDeadline(DateTime d) => setState(() => _deadline.value = d);

  Future<void> _pickDate() async {
    final current = _current;
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;
    _setDeadline(
      DateTime(date.year, date.month, date.day, current.hour, current.minute),
    );
  }

  Future<void> _pickTime() async {
    final current = _current;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) return;
    _setDeadline(
      DateTime(
        current.year,
        current.month,
        current.day,
        time.hour,
        time.minute,
      ),
    );
  }

  /// Quick preset: [daysFromToday] at the currently chosen time, or 23:59
  /// when that time has already passed today.
  void _preset(int daysFromToday) {
    final now = DateTime.now();
    final t = _current;
    var d = DateTime(
      now.year,
      now.month,
      now.day + daysFromToday,
      t.hour,
      t.minute,
    );
    if (d.isBefore(now)) {
      d = DateTime(now.year, now.month, now.day + daysFromToday, 23, 59);
    }
    _setDeadline(d);
  }

  bool _isPreset(int daysFromToday) {
    final d = _deadline.value;
    if (d == null) return false;
    final now = DateTime.now();
    return DateUtils.isSameDay(
      d,
      DateTime(now.year, now.month, now.day + daysFromToday),
    );
  }

  String? _validateDeadline() {
    final d = _deadline.value;
    if (d == null) return 'Choose a deadline';
    // A new task cannot be due in the past; editing an existing past
    // deadline is allowed so overdue work can still be renamed etc.
    final unchanged = _isEdit && d == widget.initial!.deadline;
    if (!unchanged && d.isBefore(DateTime.now())) {
      return 'Deadline must be in the future';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final actions = ref.read(taskActionsProvider.notifier);
    final title = _title.value.text.trim();
    final desc = _description.value.text.trim();
    try {
      if (_isEdit) {
        await actions.save(
          widget.initial!.copyWith(
            title: title,
            description: () => desc.isEmpty ? null : desc,
            subjectId: () => _subjectId.value,
            deadline: () => _deadline.value,
          ),
        );
      } else {
        await actions.add(
          TaskDraft(
            title: title,
            description: desc,
            subjectId: _subjectId.value,
            deadline: _deadline.value!,
          ),
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isEdit ? 'Task updated' : 'Task created')),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjects = ref.watch(subjectsProvider).value ?? const [];
    final deadline = _deadline.value;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    // Guard against a subject that was deleted while the form was open.
    final selectedSubject = subjects.any((x) => x.id == _subjectId.value)
        ? _subjectId.value
        : null;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: Text(_isEdit ? 'Edit task' : 'New task'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(kGutter, 8, kGutter, 32),
          children: [
            const _Label('Title', required: true),
            TextFormField(
              key: const Key('task-title-field'),
              controller: _title.value,
              decoration: const InputDecoration(
                hintText: 'e.g. Physics lab report',
              ),
              style: text.bodyLarge,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 200,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
            ),
            const SizedBox(height: 8),
            const _Label('Description', hint: 'optional'),
            TextFormField(
              key: const Key('task-description-field'),
              controller: _description.value,
              decoration: const InputDecoration(
                hintText: 'Notes, links, page numbers…',
              ),
              style: text.bodyLarge,
              textCapitalization: TextCapitalization.sentences,
              minLines: 2,
              maxLines: 5,
            ),
            const SizedBox(height: 20),
            const _Label('Subject'),
            Wrap(
              key: const Key('task-subject-field'),
              spacing: 8,
              runSpacing: 8,
              children: [
                _SubjectChip(
                  label: 'None',
                  selected: selectedSubject == null,
                  onTap: () => setState(() => _subjectId.value = null),
                ),
                for (final x in subjects)
                  _SubjectChip(
                    label: x.name,
                    color: Color(x.colorValue),
                    selected: selectedSubject == x.id,
                    onTap: () => setState(() => _subjectId.value = x.id),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const _Label('Deadline', required: true),
            FormField<DateTime>(
              validator: (_) => _validateDeadline(),
              builder: (field) {
                Future<void> run(Future<void> Function() f) async {
                  await f();
                  field.didChange(_deadline.value);
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: _PickerButton(
                            icon: Icons.event_outlined,
                            label: deadline == null
                                ? 'Choose date'
                                : DateFormat('EEE d MMM').format(deadline),
                            semanticHint: 'Change date',
                            error: field.hasError,
                            onTap: () => run(_pickDate),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: _PickerButton(
                            icon: Icons.schedule,
                            label: deadline == null
                                ? 'Time'
                                : DateFormat.Hm().format(deadline),
                            semanticHint: 'Change time',
                            error: field.hasError,
                            onTap: () => run(_pickTime),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (label, days) in const [
                          ('Today', 0),
                          ('Tomorrow', 1),
                          ('Next week', 7),
                        ])
                          _SubjectChip(
                            label: label,
                            selected: _isPreset(days),
                            onTap: () {
                              _preset(days);
                              field.didChange(_deadline.value);
                            },
                          ),
                      ],
                    ),
                    if (field.hasError) ...[
                      const SizedBox(height: 8),
                      Text(
                        field.errorText!,
                        style: text.labelMedium?.copyWith(color: s.error),
                      ),
                    ],
                  ],
                );
              },
            ),
            if (deadline != null) ...[
              const SizedBox(height: 16),
              _DueHint(deadline: deadline),
            ],
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('task-save-button'),
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: s.onPrimary,
                        ),
                      )
                    : Icon(_isEdit ? Icons.save_outlined : Icons.add),
                label: Text(_isEdit ? 'Save changes' : 'Create task'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Visible label above a field (never placeholder-only).
class _Label extends StatelessWidget {
  const _Label(this.text, {this.required = false, this.hint});
  final String text;
  final bool required;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme.labelMedium;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text.rich(
        TextSpan(
          text: text,
          style: t?.copyWith(fontSize: 14),
          children: [
            if (required)
              TextSpan(
                text: ' *',
                style: TextStyle(color: s.error),
              ),
            if (hint != null)
              TextSpan(
                text: ' ($hint)',
                style: TextStyle(
                  color: s.onSurfaceVariant,
                  fontWeight: FontWeight.w400,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Radio-style chip: filled indigo when selected.
class _SubjectChip extends StatelessWidget {
  const _SubjectChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: AppTheme.fast,
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: selected ? s.primaryContainer : s.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected
                    ? s.primary
                    : StatusColors.of(context).fieldBorder,
                width: selected ? 2 : 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (color != null) ...[
                  SubjectDot(color: color!, size: 10),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: text.labelMedium?.copyWith(
                    fontSize: 14,
                    color: selected ? s.onPrimaryContainer : s.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({
    required this.icon,
    required this.label,
    required this.semanticHint,
    required this.onTap,
    this.error = false,
  });

  final IconData icon;
  final String label;
  final String semanticHint;
  final VoidCallback onTap;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: '$semanticHint, $label',
      excludeSemantics: true,
      child: Material(
        color: s.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: error ? s.error : StatusColors.of(context).fieldBorder,
            width: 1.5,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Icon(icon, size: 20, color: s.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Due in 1 day 6 h — you'll get a reminder" status line.
class _DueHint extends StatelessWidget {
  const _DueHint({required this.deadline});
  final DateTime deadline;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final left = deadline.difference(DateTime.now());
    final past = left.isNegative;
    final bg = past ? s.errorContainer : s.primaryContainer;
    final fg = past ? s.onErrorContainer : s.onPrimaryContainer;
    final message = past
        ? 'This time has already passed.'
        : 'Due in ${formatSpan(left)} — you\'ll get a reminder within 24 h of the deadline.';
    return AnimatedContainer(
      duration: AppTheme.medium,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            past ? Icons.error_outline : Icons.notifications_active_outlined,
            size: 20,
            color: fg,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: text.bodySmall?.copyWith(color: fg)),
          ),
        ],
      ),
    );
  }
}
