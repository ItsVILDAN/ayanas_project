import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Current time, refreshed at every minute boundary (for "Now" / "40 min
/// left" in the schedule) and on app resume, so "today" and "overdue" stay
/// correct after the app sat in background.
final nowProvider = Provider<DateTime>((ref) {
  final now = DateTime.now();
  final nextMinute = Duration(
    seconds: 60 - now.second,
    milliseconds: -now.millisecond,
  );
  final timer = Timer(nextMinute, ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return now;
});
