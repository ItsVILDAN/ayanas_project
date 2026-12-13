import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/subject.dart';
import 'subject_providers.dart';

class SubjectsScreen extends ConsumerWidget {
  const SubjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = ref.watch(subjectsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Subjects')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add-subject',
        tooltip: 'Add subject',
        onPressed: () => _add(context, ref),
        child: const Icon(Icons.add),
      ),
      body: switch (subjects) {
        AsyncData(:final value) when value.isEmpty => EmptyView(
          icon: Icons.category_outlined,
          title: 'No subjects',
          message: 'Subjects group your tasks and classes.',
          actions: [
            FilledButton(
              onPressed: () => _add(context, ref),
              child: const Text('Add subject'),
            ),
          ],
        ),
        AsyncData(:final value) => ListView.builder(
          itemCount: value.length,
          itemBuilder: (context, i) {
            final s = value[i];
            return ListTile(
              leading: CircleAvatar(backgroundColor: Color(s.colorValue)),
              title: Text(s.name),
              trailing: IconButton(
                tooltip: 'Delete ${s.name}',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context, ref, s),
              ),
            );
          },
        ),
        AsyncError(:final error) => ErrorView(
          message: '$error',
          onRetry: () => ref.invalidate(subjectsProvider),
        ),
        _ => const LoadingView(),
      },
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final result = await showDialog<(String, int)>(
      context: context,
      builder: (_) => const _SubjectDialog(),
    );
    if (result != null) {
      await ref.read(subjectActionsProvider.notifier).add(result.$1, result.$2);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Subject s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Delete ${s.name}?'),
        content: const Text(
          'Classes for this subject will be removed from the schedule. '
          'Tasks are kept but will have no subject.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(subjectActionsProvider.notifier).delete(s.id);
    }
  }
}

class _SubjectDialog extends StatefulWidget {
  const _SubjectDialog();
  @override
  State<_SubjectDialog> createState() => _SubjectDialogState();
}

class _SubjectDialogState extends State<_SubjectDialog> {
  final _name = TextEditingController();
  int _color = subjectPalette.first;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a name');
      return;
    }
    Navigator.pop(context, (name, _color));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('New subject'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _name,
          autofocus: true,
          maxLength: 80,
          decoration: InputDecoration(labelText: 'Name', errorText: _error),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, c) in subjectPalette.indexed)
              Semantics(
                label: 'Colour ${i + 1}',
                selected: c == _color,
                button: true,
                excludeSemantics: true,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => _color = c),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: Color(c),
                    child: c == _color
                        ? Icon(
                            Icons.check,
                            color: StatusColors.of(context).onSwatch,
                          )
                        : null,
                  ),
                ),
              ),
          ],
        ),
      ],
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
