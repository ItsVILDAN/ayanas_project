import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../data/subject_repository_impl.dart';
import '../domain/subject.dart';

final subjectRepositoryProvider = Provider<SubjectRepository>(
  (ref) => SubjectRepositoryImpl(ref.watch(appDatabaseProvider).subjectDao),
);

final subjectsProvider = StreamProvider<List<Subject>>(
  (ref) => ref.watch(subjectRepositoryProvider).watchSubjects(),
);

/// Lookup by id for list rendering; empty while loading.
final subjectMapProvider = Provider<Map<int, Subject>>((ref) {
  final subjects = ref.watch(subjectsProvider).value ?? const [];
  return {for (final s in subjects) s.id: s};
});

/// Commands for the subjects screen (add / delete go through the repository).
class SubjectActions extends Notifier<void> {
  @override
  void build() {}

  SubjectRepository get _repo => ref.read(subjectRepositoryProvider);

  Future<int> add(String name, int colorValue) =>
      _repo.addSubject(name.trim(), colorValue);

  /// Schedule entries of the subject are removed (cascade); its tasks keep
  /// existing without a subject.
  Future<void> delete(int id) => _repo.deleteSubject(id);
}

final subjectActionsProvider = NotifierProvider<SubjectActions, void>(
  SubjectActions.new,
);
