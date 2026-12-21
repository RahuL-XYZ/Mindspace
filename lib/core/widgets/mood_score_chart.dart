import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../features/mood/data/models/mood_entry.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../utils/date_utils.dart';
import 'app_card.dart';

/// Daily averages of the five mood categories, plotted on a calendar scale.
class MoodScoreChart extends StatelessWidget {
  const MoodScoreChart({
    super.key,
    required this.scores,
    required this.emptyMessage,
    this.title,
    this.start,
    this.end,
  });

  final Map<DateTime, double> scores;
  final String emptyMessage;
  final String? title;
  final DateTime? start;
  final DateTime? end;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final dates = scores.keys.toList()..sort();
    final count = dates.length;
    final latest = dates.lastOrNull;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title!, style: text.titleLarge),
            const SizedBox(height: AppDimensions.sm),
          ],
          if (latest == null)
            Text(emptyMessage, style: text.bodyMedium)
          else ...[
            Text('Average mood score (1–5)', style: text.labelLarge),
            const SizedBox(height: AppDimensions.xs),
            Text(
              'Anxious 1 · Low 2 · Okay 3 · Good 4 · Great 5',
              style: text.bodySmall,
            ),
            const SizedBox(height: AppDimensions.md),
            _buildPlot(context, dates),
            const SizedBox(height: AppDimensions.sm),
            Text(
              '${AppDateUtils.formatShortDate(latest)} · Latest daily average ${scores[latest]!.toStringAsFixed(1)}/5',
              style: text.bodySmall,
            ),
            Text(
              count == 1
                  ? '1 day with a check-in'
                  : '$count days with check-ins',
              style: text.bodySmall,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPlot(BuildContext context, List<DateTime> dates) {
    final colors = context.mindspaceColors;
    final axisText = Theme.of(context).textTheme.labelSmall!;
    DateTime utcDay(DateTime date) =>
        DateTime.utc(date.year, date.month, date.day);
    final first = utcDay(start ?? dates.first);
    final last = utcDay(end ?? dates.last);
    final span = last.difference(first).inDays;
    final dateLabel = DateFormat.Md();
    String labelFor(double x) =>
        dateLabel.format(first.add(Duration(days: x.round())));
    final spots = [
      for (final date in dates)
        FlSpot(utcDay(date).difference(first).inDays.toDouble(), scores[date]!),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final fontSize = MediaQuery.textScalerOf(context)
            .scale(axisText.fontSize!);
        final labelSlots = (constraints.maxWidth / (fontSize * 4.3))
            .floor()
            .clamp(1, 7);
        final interval = math
            .max(1, (span / math.max(1, labelSlots - 1)).ceil())
            .toDouble();
        return ExcludeSemantics(
          child: SizedBox(
            height:
                (constraints.maxWidth * 0.55).clamp(140.0, 220.0) + fontSize,
            child: LineChart(
              duration: AppDimensions.transition(context),
              LineChartData(
                minX: span == 0 ? -1 : -0.12,
                maxX: span == 0 ? 1 : span + 0.12,
                minY: 0.8,
                maxY: 5.2,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (_) =>
                      FlLine(color: colors.chartGrid, strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      minIncluded: false,
                      maxIncluded: false,
                      reservedSize: fontSize + AppDimensions.md,
                      getTitlesWidget: (value, meta) {
                        if (value != 1 && value != 3 && value != 5) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          space: AppDimensions.sm,
                          child: Text('${value.toInt()}', style: axisText),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: interval,
                      minIncluded: false,
                      maxIncluded: false,
                      reservedSize: fontSize * 1.6 + AppDimensions.sm,
                      getTitlesWidget: (value, meta) {
                        if (value < 0 ||
                            value > span ||
                            (labelSlots == 1 && value != 0)) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          space: AppDimensions.xs,
                          fitInside: SideTitleFitInsideData.fromTitleMeta(
                            meta,
                            distanceFromEdge: 0,
                          ),
                          child: Text(labelFor(value), style: axisText),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => colors.surfaceElevated,
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    getTooltipItems: (touched) => [
                      for (final spot in touched)
                        LineTooltipItem(
                          '${labelFor(spot.x)}\n${spot.y.toStringAsFixed(1)}/5',
                          axisText.copyWith(color: colors.textPrimary),
                        ),
                    ],
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    color: colors.chartPrimary,
                    barWidth: 2,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: spots.length <= 40,
                      getDotPainter: (spot, _, _, _) => FlDotCirclePainter(
                        radius: 3.5,
                        color: MoodLevel.values[spot.y.round() - 1].color,
                        strokeColor: colors.chartPrimary,
                        strokeWidth: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
