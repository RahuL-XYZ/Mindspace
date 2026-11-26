import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../mood/data/models/mood_entry.dart';

/// 7-day mood trend line chart styled with Mindspace's warm honey & lime palette.
class WeeklyMoodChart extends StatelessWidget {
  const WeeklyMoodChart({
    super.key,
    required this.entries,
  });

  final List<MoodEntry> entries;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final now = DateTime.now();
    final days = List.generate(
      7,
      (i) => AppDateUtils.dateOnly(now.subtract(Duration(days: 6 - i))),
    );

    final spots = <FlSpot>[];
    for (var i = 0; i < days.length; i++) {
      final day = days[i];
      final dayEntries = entries
          .where((e) => AppDateUtils.isSameDay(e.createdAt, day))
          .toList();
      if (dayEntries.isNotEmpty) {
        final avg = dayEntries
                .map((e) => e.mood.score)
                .reduce((a, b) => a + b) /
            dayEntries.length;
        spots.add(FlSpot(i.toDouble(), avg));
      }
    }

    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (spots.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppDimensions.xl),
              child: Center(
                child: Text(
                  'Check in with your mood to see your 7-day trend here.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            SizedBox(
              height: 156,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: 6,
                  minY: 1,
                  maxY: 5,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 1,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: colors.border.withValues(alpha: 0.7),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        reservedSize: 28,
                        getTitlesWidget: (val, meta) {
                          const labels = {1: '1', 3: '3', 5: '5'};
                          final label = labels[val.toInt()];
                          if (label == null) return const SizedBox.shrink();
                          return Text(
                            label,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        getTitlesWidget: (val, meta) {
                          final idx = val.toInt();
                          if (idx < 0 || idx >= days.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              AppDateUtils.formatDayShort(days[idx]),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: colors.primary,
                      barWidth: 3.5,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, bar, index) =>
                            FlDotCirclePainter(
                          radius: 4.5,
                          color: colors.secondary,
                          strokeWidth: 2,
                          strokeColor: colors.inkButton,
                        ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: [
                            colors.primary.withValues(alpha: 0.25),
                            colors.secondary.withValues(alpha: 0.04),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
