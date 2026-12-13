import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Current time, re-read whenever the provider is invalidated (on app resume)
/// so "today" and "overdue" stay correct after the app sat in background.
final nowProvider = Provider<DateTime>((ref) => DateTime.now());
