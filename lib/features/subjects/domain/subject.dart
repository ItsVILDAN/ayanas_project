import 'package:flutter/foundation.dart';

@immutable
class Subject {
  const Subject({
    required this.id,
    required this.name,
    required this.colorValue,
  });

  final int id;
  final String name;
  final int colorValue;

  @override
  bool operator ==(Object other) =>
      other is Subject &&
      other.id == id &&
      other.name == name &&
      other.colorValue == colorValue;

  @override
  int get hashCode => Object.hash(id, name, colorValue);
}

abstract interface class SubjectRepository {
  Stream<List<Subject>> watchSubjects();
  Future<int> addSubject(String name, int colorValue);

  /// Deletes the subject. Its schedule entries are deleted (cascade) and its
  /// tasks keep existing without a subject (set null).
  Future<void> deleteSubject(int id);
}

/// Palette offered when creating a subject.
const subjectPalette = <int>[
  0xFF3F51B5,
  0xFF00897B,
  0xFFE65100,
  0xFF8E24AA,
  0xFFC62828,
  0xFF2E7D32,
  0xFF0277BD,
  0xFF6D4C41,
];
