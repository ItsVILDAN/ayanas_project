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
  0xFF4F46E5,
  0xFF0D9488,
  0xFFEA580C,
  0xFF9333EA,
  0xFFDC2626,
  0xFF059669,
  0xFF0284C7,
  0xFF92400E,
];
