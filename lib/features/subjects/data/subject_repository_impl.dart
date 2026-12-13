import '../domain/subject.dart';
import 'subject_dao.dart';

class SubjectRepositoryImpl implements SubjectRepository {
  SubjectRepositoryImpl(this._dao);
  final SubjectDao _dao;

  @override
  Stream<List<Subject>> watchSubjects() => _dao.watchAll().map(
    (rows) => rows
        .map((r) => Subject(id: r.id, name: r.name, colorValue: r.colorValue))
        .toList(),
  );

  @override
  Future<int> addSubject(String name, int colorValue) =>
      _dao.insertSubject(name.trim(), colorValue);

  @override
  Future<void> deleteSubject(int id) => _dao.deleteById(id);
}
