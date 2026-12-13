import 'package:flutter/foundation.dart';

enum TaskSource { local, remote }

/// Application-level assignment entity, independent of storage and network.
@immutable
class Task {
  const Task({
    required this.id,
    required this.title,
    this.description,
    this.subjectId,
    this.deadline,
    this.isCompleted = false,
    required this.createdAt,
    this.source = TaskSource.local,
    this.remoteId,
    this.remoteUserId,
  });

  final int id;
  final String title;
  final String? description;
  final int? subjectId;

  /// `null` for imported sample tasks, which have no real deadline.
  final DateTime? deadline;
  final bool isCompleted;
  final DateTime createdAt;
  final TaskSource source;
  final int? remoteId;

  /// DummyJSON user who owns an imported task; null for local tasks.
  final int? remoteUserId;

  /// Identicon for the owner of an imported task (loaded and cached by
  /// cached_network_image in the UI).
  String? get ownerAvatarUrl => remoteUserId == null
      ? null
      : 'https://dummyjson.com/icon/user-$remoteUserId/128';

  bool isOverdue(DateTime now) =>
      !isCompleted && deadline != null && deadline!.isBefore(now);

  Task copyWith({
    String? title,
    ValueGetter<String?>? description,
    ValueGetter<int?>? subjectId,
    ValueGetter<DateTime?>? deadline,
    bool? isCompleted,
  }) => Task(
    id: id,
    title: title ?? this.title,
    description: description != null ? description() : this.description,
    subjectId: subjectId != null ? subjectId() : this.subjectId,
    deadline: deadline != null ? deadline() : this.deadline,
    isCompleted: isCompleted ?? this.isCompleted,
    createdAt: createdAt,
    source: source,
    remoteId: remoteId,
    remoteUserId: remoteUserId,
  );

  @override
  bool operator ==(Object other) =>
      other is Task &&
      other.id == id &&
      other.title == title &&
      other.description == description &&
      other.subjectId == subjectId &&
      other.deadline == deadline &&
      other.isCompleted == isCompleted &&
      other.createdAt == createdAt &&
      other.source == source &&
      other.remoteId == remoteId &&
      other.remoteUserId == remoteUserId;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    description,
    subjectId,
    deadline,
    isCompleted,
    createdAt,
    source,
    remoteId,
    remoteUserId,
  );

  @override
  String toString() => 'Task($id, $title, completed: $isCompleted)';
}

/// Values entered by the user when creating a task.
@immutable
class TaskDraft {
  const TaskDraft({
    required this.title,
    this.description,
    this.subjectId,
    required this.deadline,
  });

  final String title;
  final String? description;
  final int? subjectId;
  final DateTime deadline;
}
