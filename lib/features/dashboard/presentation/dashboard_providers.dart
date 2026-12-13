import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/clock.dart';
import '../../tasks/presentation/task_providers.dart';
import '../domain/dashboard_summary.dart';

/// Dashboard numbers and sections, derived from the observed task stream.
final dashboardSummaryProvider = Provider<AsyncValue<DashboardSummary>>((ref) {
  final now = ref.watch(nowProvider);
  return ref
      .watch(tasksProvider)
      .whenData((t) => DashboardSummary.from(t, now));
});
