import 'package:intl/intl.dart';

String formatDeadline(DateTime d, DateTime now) {
  final diff = _dayDiff(d, now);
  final time = DateFormat.Hm().format(d);
  return switch (diff) {
    0 => 'Today, $time',
    1 => 'Tomorrow, $time',
    -1 => 'Yesterday, $time',
    _ => DateFormat('EEE d MMM, HH:mm').format(d),
  };
}

/// Compact form used in list rows: "18:00", "tomorrow 09:00", "Fri 18 Dec".
String formatDueShort(DateTime d, DateTime now) {
  final time = DateFormat.Hm().format(d);
  return switch (_dayDiff(d, now)) {
    0 => time,
    1 => 'tomorrow $time',
    -1 => 'yesterday',
    _ => DateFormat('EEE d MMM').format(d),
  };
}

/// "2 days 4 h", "5 h 20 min", "40 min".
String formatSpan(Duration d) {
  final days = d.inDays, hours = d.inHours % 24, minutes = d.inMinutes % 60;
  if (days > 0) {
    return hours > 0
        ? '$days ${days == 1 ? 'day' : 'days'} $hours h'
        : '$days ${days == 1 ? 'day' : 'days'}';
  }
  if (d.inHours > 0) return minutes > 0 ? '$hours h $minutes min' : '$hours h';
  return '${d.inMinutes.clamp(1, 59)} min';
}

int _dayDiff(DateTime d, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  return day.difference(today).inDays;
}
