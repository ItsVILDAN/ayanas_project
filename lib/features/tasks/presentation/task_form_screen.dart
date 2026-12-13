import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/state_views.dart';
import '../../subjects/presentation/subject_providers.dart';
import '../domain/task.dart';
import 'task_providers.dart';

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

  Future<void> _pickDeadline() async {
    final current = _deadline.value ?? _defaultDeadline();
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (!mounted) return;
    final t = time ?? TimeOfDay.fromDateTime(current);
    setState(
      () => _deadline.value = DateTime(
        date.year,
        date.month,
        date.day,
        t.hour,
        t.minute,
      ),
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
    // Guard against a subject that was deleted while the form was open.
    final selectedSubject = subjects.any((s) => s.id == _subjectId.value)
        ? _subjectId.value
        : null;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit task' : 'New task')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('task-title-field'),
              controller: _title.value,
              decoration: const InputDecoration(labelText: 'Title *'),
              textInputAction: TextInputAction.next,
              maxLength: 200,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('task-description-field'),
              controller: _description.value,
              decoration: const InputDecoration(labelText: 'Description'),
              minLines: 2,
              maxLines: 5,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int?>(
              key: const Key('task-subject-field'),
              initialValue: selectedSubject,
              decoration: const InputDecoration(labelText: 'Subject'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('None')),
                for (final s in subjects)
                  DropdownMenuItem<int?>(
                    value: s.id,
                    child: Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 14,
                          color: Color(s.colorValue),
                        ),
                        const SizedBox(width: 8),
                        Text(s.name),
                      ],
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _subjectId.value = v),
            ),
            const SizedBox(height: 16),
            FormField<DateTime>(
              validator: (_) => _validateDeadline(),
              builder: (field) => InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Deadline *',
                  errorText: field.errorText,
                ),
                child: InkWell(
                  onTap: () async {
                    await _pickDeadline();
                    field.didChange(_deadline.value);
                  },
                  child: Row(
                    children: [
                      const Icon(Icons.event),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          deadline == null
                              ? 'Choose date and time'
                              : DateFormat('EEE d MMM y, HH:mm')
                                    .format(deadline),
                        ),
                      ),
                      const Icon(
                        Icons.edit_calendar,
                        semanticLabel: 'Change deadline',
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('task-save-button'),
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(_isEdit ? 'Save changes' : 'Create task'),
            ),
          ],
        ),
      ),
    );
  }
}
