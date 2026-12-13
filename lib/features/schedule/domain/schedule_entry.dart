import 'package:flutter/foundation.dart';

/// One weekly class. [dayOfWeek] uses [DateTime.weekday] (1 = Monday).
@immutable
class ScheduleEntry {
  const ScheduleEntry({
    required this.id,
    required this.subjectId,
    required this.dayOfWeek,
    required this.startMinutes,
    required this.endMinutes,
    this.room,
  });

  final int id;
  final int subjectId;
  final int dayOfWeek;
  final int startMinutes;
  final int endMinutes;
  final String? room;
}

@immutable
class ScheduleEntryDraft {
  const ScheduleEntryDraft({
    required this.subjectId,
    required this.dayOfWeek,
    required this.startMinutes,
    required this.endMinutes,
    this.room,
  });

  final int subjectId;
  final int dayOfWeek;
  final int startMinutes;
  final int endMinutes;
  final String? room;

  /// Returns an error message, or null if the draft is valid.
  String? validate() {
    if (dayOfWeek < 1 || dayOfWeek > 7) return 'Choose a day of the week.';
    if (endMinutes <= startMinutes) return 'End time must be after start time.';
    return null;
  }
}

abstract interface class ScheduleRepository {
  Stream<List<ScheduleEntry>> watchEntries();
  Future<int> addEntry(ScheduleEntryDraft draft);
  Future<void> deleteEntry(int id);
}

String formatMinutes(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

const weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
