import 'package:flutter/material.dart';

import '../../../../core/widgets/mood_score_chart.dart';
import '../../../mood/data/models/mood_entry.dart';

class WeeklyMoodChart extends StatelessWidget {
  const WeeklyMoodChart({super.key, required this.entries, this.end});

  final List<MoodEntry> entries;
  final DateTime? end;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(end ?? DateTime.now());
    final start = DateTime(today.year, today.month, today.day - 6);
    final totals = <DateTime, int>{};
    final counts = <DateTime, int>{};
    for (final entry in entries) {
      final day = DateUtils.dateOnly(entry.createdAt);
      if (day.isBefore(start) || day.isAfter(today)) continue;
      totals.update(
        day,
        (sum) => sum + entry.mood.score,
        ifAbsent: () => entry.mood.score,
      );
      counts.update(day, (count) => count + 1, ifAbsent: () => 1);
    }
    return MoodScoreChart(
      start: start,
      end: today,
      scores: {for (final day in totals.keys) day: totals[day]! / counts[day]!},
      emptyMessage: 'Check in with your mood to see your seven-day trend here.',
    );
  }
}
