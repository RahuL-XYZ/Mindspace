import 'package:flutter/material.dart';

import '../../../../core/widgets/mood_score_chart.dart';
import '../../providers/insights_provider.dart';

class MoodTrendChart extends StatelessWidget {
  const MoodTrendChart({super.key, required this.points});

  final List<MoodTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    return MoodScoreChart(
      title: 'Mood Trend',
      scores: {for (final point in points) point.date: point.averageScore},
      emptyMessage: 'Log a mood in this period to start seeing your trend.',
    );
  }
}
