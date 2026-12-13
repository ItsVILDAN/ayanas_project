import 'package:intl/intl.dart';

String formatDeadline(DateTime d, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = day.difference(today).inDays;
  final time = DateFormat.Hm().format(d);
  return switch (diff) {
    0 => 'Today, $time',
    1 => 'Tomorrow, $time',
    -1 => 'Yesterday, $time',
    _ => DateFormat('EEE d MMM, HH:mm').format(d),
  };
}
